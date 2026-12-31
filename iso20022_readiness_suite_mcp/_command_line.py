# Copyright (C) 2023-2026 Sebastien Rousseau.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
# http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or
# implied.
# See the License for the specific language governing permissions and
# limitations under the License.

"""The command line of ``iso20022-readiness-suite-mcp``.

The definition behind ``--help``, and the source of the manual page: ``make
man`` reads :func:`build_parser`.
"""

from __future__ import annotations

import argparse

from iso20022_readiness_suite_mcp import __version__, _cli, _transports

DESCRIPTION = (
    f"iso20022-readiness-suite-mcp {__version__}: an MCP server. "
    "Speaks stdio by default; --transport=http serves authenticated "
    "streamable HTTP for shared multi-tenant deployments (OAuth 2.1 "
    "via the ISO20022_READINESS_OAUTH_* environment variables, or "
    "the static dev-mode ISO20022_READINESS_TOKEN token); "
    "--transport=streamable-http and --transport=sse serve the "
    "suite's unauthenticated HTTP transports on --host/--port."
)


def build_parser() -> argparse.ArgumentParser:
    """Build the parser: the suite's flags, and those of this server."""
    parser = argparse.ArgumentParser(
        prog="iso20022-readiness-suite-mcp",
        description=DESCRIPTION,
        # ``_cli.add_arguments`` defines ``--transport`` with the
        # suite's three choices; the definition below replaces it with
        # the four this server speaks while keeping ``--host``/``--port``.
        conflict_handler="resolve",
    )
    parser.add_argument(
        "--version",
        action="version",
        version=f"iso20022-readiness-suite-mcp {__version__}",
    )
    _cli.add_arguments(parser)
    parser.add_argument(
        "--transport",
        choices=("stdio", "http", *_transports.TRANSPORTS[1:]),
        default="stdio",
        help=(
            "how to talk to the client: stdio (default; the client spawns "
            "this process), http (authenticated streamable HTTP on --bind: "
            "every caller needs a bearer token), streamable-http (HTTP at "
            "--host:--port/mcp, protocol 2026-07-28 and 2025-11-25, no auth) "
            "or sse (the older HTTP+SSE transport at /sse and /messages/, no "
            "auth)"
        ),
    )
    parser.add_argument(
        "--bind",
        default=None,
        metavar="HOST:PORT",
        help="Address for --transport=http (default: 127.0.0.1:8080).",
    )
    parser.add_argument(
        "--otel-endpoint",
        default=None,
        metavar="URL",
        help="Enable OpenTelemetry tracing and export spans to this OTLP/HTTP "
        "endpoint (requires the [otel] extra). Falls back to "
        "OTEL_EXPORTER_OTLP_ENDPOINT. Applies to every transport.",
    )
    return parser
