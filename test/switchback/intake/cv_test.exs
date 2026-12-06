defmodule Switchback.Intake.CVTest do
  use ExUnit.Case, async: true

  alias Switchback.Intake.CV

  defp docx(xml) do
    {:ok, {_name, bin}} = :zip.create(~c"cv.docx", [{~c"word/document.xml", xml}], [:memory])
    bin
  end

  test "a PDF becomes a base64 application/pdf document block" do
    bytes = "%PDF-1.4 sample"

    assert {:ok, %{kind: :pdf, document: document}} = CV.prepare("ana-cv.pdf", bytes)

    assert document == %{
             "type" => "document",
             "title" => "ana-cv.pdf",
             "source" => %{
               "type" => "base64",
               "media_type" => "application/pdf",
               "data" => Base.encode64(bytes)
             }
           }
  end

  test "a TXT file becomes a plain-text document block" do
    assert {:ok, %{kind: :txt, document: document}} = CV.prepare("ana-cv.TXT", "Elixir, 4 years")

    assert document["source"] == %{
             "type" => "text",
             "media_type" => "text/plain",
             "data" => "Elixir, 4 years"
           }
  end

  test "a DOCX becomes its plain text, paragraph by paragraph" do
    xml =
      ~s(<w:document><w:body><w:p><w:r><w:t>Ana &amp; Co</w:t></w:r></w:p>) <>
        ~s(<w:p><w:r><w:t xml:space="preserve">Elixir </w:t></w:r><w:r><w:t>5 years</w:t></w:r></w:p></w:body></w:document>)

    assert {:ok, %{kind: :docx, document: document}} = CV.prepare("ana-cv.docx", docx(xml))
    assert document["source"]["type"] == "text"
    assert document["source"]["data"] == "Ana & Co\nElixir 5 years"
  end

  test "an unreadable DOCX returns an error tuple, not a crash" do
    assert {:error, :unreadable} = CV.prepare("ana-cv.docx", "not a zip")
    assert {:error, :unreadable} = CV.prepare("ana-cv.docx", "")
  end

  test "a DOCX whose header understates its size is still refused once unzipped" do
    zip = docx(:binary.copy("a", 21_000_000))
    {central, _} = :binary.match(zip, <<0x50, 0x4B, 1, 2>>)
    skip = central + 24
    <<head::binary-size(^skip), _declared::little-32, tail::binary>> = zip
    lying = <<head::binary, 1000::little-32, tail::binary>>

    assert {:ok, [_comment, {:zip_file, _, info, _, _, _}]} = :zip.list_dir(lying)
    assert elem(info, 1) == 1000
    assert {:error, :unreadable} = CV.prepare("ana-cv.docx", lying)
  end

  test "a DOCX that inflates past the cap is refused before it is unzipped" do
    assert {:error, :unreadable} = CV.prepare("ana-cv.docx", docx(:binary.copy("a", 21_000_000)))
  end

  test "a DOCX without document.xml is unreadable" do
    {:ok, {_name, bin}} = :zip.create(~c"cv.docx", [{~c"other.xml", "<a/>"}], [:memory])
    assert {:error, :unreadable} = CV.prepare("ana-cv.docx", bin)
  end

  test "a file with no text is reported as empty" do
    assert {:error, :empty} = CV.prepare("ana-cv.txt", "  \n ")
  end

  test "any other type is refused" do
    assert {:error, :unsupported} = CV.prepare("ana-cv.pages", "x")
    assert {:error, :unsupported} = CV.prepare("ana-cv", "x")
  end

  test "supported?/1 and kind/1 go by the extension" do
    assert CV.kind("a.PDF") == :pdf
    assert CV.kind("a.docx") == :docx
    assert CV.kind("a.pages") == nil
    assert CV.supported?("a.txt")
    refute CV.supported?("a.pages")
  end
end
