-module(crafting_app).

-behaviour(application).

-export([start/2, stop/1]).

-include_lib("kernel/include/logger.hrl").

start(_StartType, _StartArgs) ->
    {ok, Port} = application:get_env(crafting, port),
    ?LOG(info, "Crafting application starting on port ~p", [Port]),

    Dispatch = cowboy_router:compile([
        {'_', [
            {"/jobs", crafting_job_handler, #{response_format => json}},
            {"/jobs/bash", crafting_job_handler, #{response_format => bash}}
        ]}
    ]),

    {ok, _} = cowboy:start_clear(
        crafting_http_listener,
        [{port, Port}],
        #{env => #{dispatch => Dispatch}}
    ),

    %% Ensure the crafting supervisor is started
    crafting_sup:start_link().

stop(_State) ->
    ok = cowboy:stop_listener(crafting_http_listener),
    ok.

%% internal functions
