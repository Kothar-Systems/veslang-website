"""The questions of the practice page."""

from builder.highlight import highlight
from builder.listings import make_tool_lines
from builder.words import mark_code


def make_question(source, verdict, reason):
    says = make_tool_lines(verdict["says"][:1]) if verdict.get("says") else ""
    answer = "No." if says else "Yes."

    return (
        f'<figure class="code"><pre tabindex="0"><code>{highlight(source, "ves")}</code></pre>'
        '<details class="answer"><summary>Does it build?</summary>'
        f"<p><b>{answer}</b> {mark_code(reason)}</p>{says}</details></figure>"
    )
