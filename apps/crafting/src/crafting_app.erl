-module(crafting_app).

-behaviour(application).

-export([start/2, stop/1]).

start(_StartType, _StartArgs) ->
    Dispatch = cowboy_router:compile([
        {'_', [
            {"/jobs", crafting_job_handler, #{response_format => json}},
            {"/jobs/bash", crafting_job_handler, #{response_format => bash}}
        ]}
    ]),

    {ok, _} = cowboy:start_clear(
        crafting_http_listener,
        [{port, 8080}],
        #{env => #{dispatch => Dispatch}}
    ),

    %% Ensure the crafting supervisor is started
    crafting_sup:start_link().

stop(_State) ->
    ok = cowboy:stop_listener(crafting_http_listener),
    ok.

%% internal functions
