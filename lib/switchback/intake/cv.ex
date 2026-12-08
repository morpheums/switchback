defmodule Switchback.Intake.CV do
  @moduledoc """
  Turns an uploaded CV into a document block for the coach. Pure: no Repo, no HTTP, nothing
  written to disk. A PDF goes as a base64 document, TXT and DOCX as plain text.
  """

  @max_docx_bytes 20_000_000
  @docx_entry ~c"word/document.xml"

  @type kind :: :pdf | :docx | :txt
  @type prepared :: %{kind: kind(), document: map()}

  @instruction "Add the skills this CV shows to my profile with the profile tools. " <>
                 "Search the skill catalogue for each one. Take each skill's years from the job dates " <>
                 "of the roles that used it, set the level by the rubric, and cite those dates and " <>
                 "years in the evidence, for example \"2019 to 2024 at Example Ltd, 5 years\"."

  @doc "The text sent with a CV: what to add and where its years come from."
  @spec instruction() :: String.t()
  def instruction, do: @instruction

  @doc "The instruction after a line with `today`, so the coach counts a role \"to now\" to that date."
  @spec instruction(Date.t()) :: String.t()
  def instruction(today), do: "Today: #{Date.to_iso8601(today)}\n" <> @instruction

  @doc "The kind of CV file by its extension, or nil when it is not supported."
  @spec kind(String.t()) :: kind() | nil
  def kind(name) do
    case name |> Path.extname() |> String.downcase() do
      ".pdf" -> :pdf
      ".docx" -> :docx
      ".txt" -> :txt
      _ -> nil
    end
  end

  @doc "Whether the file name has an extension the CV import accepts."
  @spec supported?(String.t()) :: boolean()
  def supported?(name), do: kind(name) != nil

  @doc "Builds the document block for `bytes`, or says why it cannot."
  @spec prepare(String.t(), binary()) ::
          {:ok, prepared()} | {:error, :unsupported | :unreadable | :empty}
  def prepare(name, bytes) when is_binary(name) and is_binary(bytes) do
    case kind(name) do
      nil -> {:error, :unsupported}
      :pdf -> pdf(name, bytes)
      :txt -> text(:txt, name, bytes)
      :docx -> docx(name, bytes)
    end
  end

  defp pdf(_name, ""), do: {:error, :empty}

  defp pdf(name, bytes) do
    source = %{
      "type" => "base64",
      "media_type" => "application/pdf",
      "data" => Base.encode64(bytes)
    }

    {:ok, %{kind: :pdf, document: document(name, source)}}
  end

  defp text(kind, name, text) do
    if String.valid?(text) and String.trim(text) != "" do
      source = %{"type" => "text", "media_type" => "text/plain", "data" => text}
      {:ok, %{kind: kind, document: document(name, source)}}
    else
      {:error, if(String.valid?(text), do: :empty, else: :unreadable)}
    end
  end

  defp docx(name, bytes) do
    with {:ok, xml} <- docx_xml(bytes) do
      text(:docx, name, xml_text(xml))
    end
  end

  defp docx_xml(bytes) do
    with {:ok, entries} <- list_zip(bytes),
         :ok <- check_size(entries),
         {:ok, [{@docx_entry, xml}]} <- unzip(bytes),
         true <- byte_size(xml) <= @max_docx_bytes do
      {:ok, xml}
    else
      _ -> {:error, :unreadable}
    end
  end

  defp list_zip(bytes) do
    case :zip.list_dir(bytes) do
      {:ok, entries} -> {:ok, entries}
      _ -> :error
    end
  end

  # The declared size is checked before inflating, and the real size after: a header can lie.
  defp check_size(entries) do
    size =
      Enum.reduce(entries, 0, fn
        {:zip_file, @docx_entry, info, _, _, _}, acc -> acc + elem(info, 1)
        _other, acc -> acc
      end)

    if size in 1..@max_docx_bytes//1, do: :ok, else: :error
  end

  defp unzip(bytes) do
    :zip.unzip(bytes, [:memory, {:file_list, [@docx_entry]}])
  end

  defp xml_text(xml) do
    xml
    |> String.replace("</w:p>", "\n")
    |> String.replace(~r/<[^>]*>/, "")
    |> unescape()
    |> String.split("\n")
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.join("\n")
  end

  defp unescape(text) do
    text
    |> String.replace("&lt;", "<")
    |> String.replace("&gt;", ">")
    |> String.replace("&quot;", "\"")
    |> String.replace("&apos;", "'")
    |> String.replace("&amp;", "&")
  end

  defp document(name, source), do: %{"type" => "document", "title" => name, "source" => source}
end
