"""Model access. Real calls use the Messages API over plain HTTPS (no SDK needed).
ScriptedModel replays canned answers so the whole pipeline can be tested offline."""
import json, os, urllib.request

API = "https://api.anthropic.com/v1/messages"


class NoKey(RuntimeError):
    pass


class Claude:
    def __init__(self, cfg):
        self.cfg = cfg
        self.key = os.environ.get("ANTHROPIC_API_KEY")
        self.usage = {"input": 0, "output": 0, "calls": 0}

    def ask(self, role, system, messages, schema_tool=None):
        """One call. `system` is sent with cache_control so the stable prefix is cached
        across turns and retries. With schema_tool the model must answer by calling it,
        which gives validated structured output instead of parsed prose."""
        if not self.key:
            raise NoKey("ANTHROPIC_API_KEY is not set")
        body = {
            "model": self.cfg["models"][role],
            "max_tokens": self.cfg["budget"]["max_output_tokens"],
            "system": [{"type": "text", "text": system, "cache_control": {"type": "ephemeral"}}],
            "messages": messages,
        }
        if schema_tool:
            body["tools"] = [schema_tool]
            body["tool_choice"] = {"type": "tool", "name": schema_tool["name"]}
        req = urllib.request.Request(API, json.dumps(body).encode(), {
            "x-api-key": self.key, "anthropic-version": "2023-06-01", "content-type": "application/json"})
        with urllib.request.urlopen(req, timeout=300) as r:
            out = json.load(r)
        u = out.get("usage", {})
        self.usage["input"] += u.get("input_tokens", 0)
        self.usage["output"] += u.get("output_tokens", 0)
        self.usage["calls"] += 1
        if schema_tool:
            return next(b["input"] for b in out["content"] if b["type"] == "tool_use")
        return "".join(b.get("text", "") for b in out["content"])


class ScriptedModel:
    """answers[role] is a list; each call pops the next item (dict for schema calls, str otherwise)."""
    def __init__(self, answers):
        self.answers = {k: list(v) for k, v in answers.items()}
        self.usage = {"input": 0, "output": 0, "calls": 0}
        self.log = []

    def ask(self, role, system, messages, schema_tool=None):
        self.usage["calls"] += 1
        self.log.append((role, messages[-1]["content"][:200] if isinstance(messages[-1]["content"], str) else ""))
        return self.answers[role].pop(0)
