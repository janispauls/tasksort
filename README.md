crafting
=====

An OTP application for sorting tasks.
Requires Erlang/OTP 28.

testing
-----
    ./rebar3 eunit
    ./rebar3 ct --sys_config=test/sys.config

running
-----
    ./rebar3 as prod release
    ./_build/prod/rel/crafting/bin/crafting [daemon|foreground]

experiencing
----
After `running` you can send example payload:

    ./scripts/run_examples.sh

or if you don't trust random scripts downloaded from internet:

    #!/bin/env bash
    curl -iH "Content-Type: application/json" --data @test/http_SUITE_data/example1.json http://localhost:8080/jobs
    curl -iH "Content-Type: application/json" --data @test/http_SUITE_data/example1.json http://localhost:8080/jobs/bash

or when testing invalid inputs

    curl -iH "Content-Type: application/json" --data @test/http_SUITE_data/cyclic_dependency.json http://localhost:8080/jobs

missing
----
For production use I would:

    * add more precise specs to all public functions.
    * add exact dependency cycle detected in error message.
    * implement input size checks, metrics and proper access logs.

