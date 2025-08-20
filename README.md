crafting
=====

An OTP application for sorting tasks.
Requires Erlang/OTP 28.

testing
-----
    ./rebar3 eunit
    ./rebar3 ct

running
-----
    ./rebar3 as prod release
    ./_build/prod/rel/crafting/bin/crafting [daemon|foreground]

experiencing
----
After `running` you can example payload:

    ./scripts/run_examples.sh

or if you don't trust random scripts downloaded from internet:

    #!/bin/env bash
    curl -iH "Content-Type: application/json" --data @test/http_SUITE_data/example1.json http://localhost:8080/jobs
    curl -iH "Content-Type: application/json" --data @test/http_SUITE_data/example1.json http://localhost:8080/jobs/bash

missing
----
* host/port configuration - currently hardcoded to `localhost:8080`
* logging - not configured.
* for production use I would also do input size checks, metrics and proper access logs.

