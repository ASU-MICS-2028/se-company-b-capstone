"""AutoCare assistant: stateless chat with Claude, plus an optional engine-sound classifier.

Layers: router -> service (ADR-002). No tables: the client sends the history each turn.
"""
