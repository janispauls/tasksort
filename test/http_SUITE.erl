-module(http_SUITE).

-compile(export_all).

-include_lib("common_test/include/ct.hrl").

suite() ->
    [{timetrap, {seconds, 30}}].

init_per_suite(Config) ->
    {ok, _} = application:ensure_all_started(inets),
    {ok, _} = application:ensure_all_started(crafting),
    {ok, Port} = application:get_env(crafting, port),
    [{port, Port} | Config].

end_per_suite(_Config) ->
    ok = application:stop(crafting),
    ok = application:stop(inets).

init_per_group(_GroupName, Config) ->
    Config.

end_per_group(_GroupName, _Config) ->
    ok.

init_per_testcase(_TestCase, Config) ->
    Config.

end_per_testcase(_TestCase, _Config) ->
    ok.

groups() ->
    [].

all() ->
    [
        test_liveness,
        test_submitting_job,
        test_malformed_json,
        test_processing_error,
        test_bash_request
    ].

test_liveness(Config) ->
    %% just testing the server starts ok
    Port = proplists:get_value(port, Config),
    {ok, {{_, 404, _}, _, _}} = httpc:request(["http://localhost:", integer_to_list(Port), "/"]),
    ok.

test_submitting_job(Config) ->
    {ok, {{_, 200, _}, _, Body}} = httpc:request(
        post,
        {
            jobs_url(Config),
            [],
            "application/json",
            read_sample("example1.json", Config)
        },
        [],
        []
    ),
    Result = decode_body(Body),
    Expected = json:decode(read_sample("expected1.json", Config)),

    Expected = Result.

test_bash_request(Config) ->
    {ok, {{_, 200, _}, _, Body}} = httpc:request(
        post,
        {
            [jobs_url(Config), "/bash"],
            [],
            "application/json",
            read_sample("example1.json", Config)
        },
        [],
        []
    ),
    Expected = read_sample("example1_bash", Config),
    Expected = list_to_binary(Body).

test_malformed_json(Config) ->
    {ok, {{_, 400, _}, _, Body}} = httpc:request(
        post,
        {
            jobs_url(Config),
            [],
            "application/json",
            ~"not a json"
        },
        [],
        []
    ),
    Result = decode_body(Body),
    #{~"error" := ~"malformed_json"} = Result.

test_processing_error(Config) ->
    {ok, {{_, 422, _}, _, Body}} = httpc:request(
        post,
        {
            jobs_url(Config),
            [],
            "application/json",
            read_sample("cyclic_dependency.json", Config)
        },
        [],
        []
    ),
    Result = decode_body(Body),
    #{~"error" := ~"processing_job_failed"} = Result.

%% helper functions
jobs_url(Config) ->
    Port = proplists:get_value(port, Config),
    ["http://localhost:", integer_to_list(Port) ++ "/jobs"].

decode_body(Body) when is_list(Body) ->
    %% decode_body/1 expects a binary, but cowboy_req:read_body/1 returns a list
    json:decode(list_to_binary(Body)).

read_sample(FileName, Config) ->
    FilePath = filename:join([proplists:get_value(data_dir, Config), FileName]),
    {ok, Binary} = file:read_file(FilePath),
    Binary.
