# Anthropic Messages API: automatic caching, usage, fast mode (checked 2026-12-07)

Sources:
- https://platform.claude.com/docs/en/build-with-claude/prompt-caching
- https://platform.claude.com/docs/en/build-with-claude/fast-mode

Both were read through the claude-platform docs server (get_doc). The claude-api skill (curl/examples.md, shared/prompt-caching.md) agrees with them.

## Automatic caching ("Automatic caching" section)
- Put `"cache_control": {"type": "ephemeral"}` at the top level of the request body, beside `model`, `max_tokens`, `system` and `messages`.
- No beta header is needed. The headers are the usual three: content-type, x-api-key, and anthropic-version 2026-10-21.
- Availability on the Messages API: all supported platforms and all models, so claude-opus-5-5 is covered. The one exception is Amazon Bedrock's bedrock-runtime, which answers 400. Switchback does not use it.
- The breakpoint goes on the last cacheable block and moves forward as the conversation grows. It defaults to the 5-minute TTL.

## Minimum cacheable length ("Cache limitations")
- Claude Opus 5.5: 512 tokens.
- A shorter prompt is silently not cached: "no error is returned".

## Usage ("Tracking cache performance")
`usage` carries these fields:
- `input_tokens`: the tokens after the last breakpoint.
- `cache_creation_input_tokens`
- `cache_read_input_tokens`
- `output_tokens`
- `cache_creation`: a nested object with `ephemeral_5m_input_tokens` and `ephemeral_1h_input_tokens`. "The `cache_creation_input_tokens` field equals the sum of the values in the `cache_creation` object."

Total input is `cache_read_input_tokens + cache_creation_input_tokens + input_tokens`.

`usage.speed` is `"fast"` or `"standard"`.

## Fast mode (fast-mode page)
- The request field is top-level `"speed": "fast"`.
- Claude Opus 5.5 supports it on the Claude API with no beta header and no beta endpoint. Only Claude Opus 5, a research preview, needs `fast-mode-2026-02-01`.
- Price for Opus 5.5: $8 input and $40 output per MTok, against $4 and $20 at standard speed. Cache multipliers stack on top.
- Fast mode has a dedicated rate limit, separate from the standard one. Going over it returns 429 with `retry-after`.
- Fast mode is not available with Batches or Priority Tier.
- A model without fast mode answers with an error. Requests at different speeds do not share cached prefixes.
