-module(crafting_job_handler).

-behaviour(cowboy_handler).

-include_lib("kernel/include/logger.hrl").

-export([init/2]).

-define(CT_APP_JSON, #{
    "content-type" => "application/json"
}).

init(Req, State) ->
    % debug req and state
    {ok, Body, Req1} = cowboy_req:read_body(Req),
    ?LOG(info, "starting request method: ~p, format: ~p", [
        cowboy_req:method(Req),
        State
    ]),
    case decode_job(Body) of
        {ok, #{~"tasks" := Tasks}} ->
            case crafting:sort_tasks(Tasks) of
                {ok, Result} ->
                    ?LOG(info, "tasks sorted successfully"),
                    return_success_response(Req1, #{~"tasks" => Result}, State);
                {error, Reason} ->
                    handle_data_error(
                        Req1,
                        #{
                            error => ~"processing_job_failed",
                            message => format_errors(Reason)
                        },
                        State
                    )
            end;
        {error, malformed_job} ->
            handle_data_error(
                Req1,
                #{
                    error => ~"malformed_job",
                    message => ~"Job structure is not valid"
                },
                State
            );
        {error, R} ->
            ?LOG(error, "error decoding job: ~p", [R]),
            handle_client_error(
                Req1,
                #{
                    error => ~"malformed_json",
                    message => ~"Request body is not a valid JSON"
                },
                State
            )
    end.

%% Private functions
return_success_response(Req, Result, #{response_format := json} = State) ->
    Req1 = cowboy_req:reply(
        200,
        ?CT_APP_JSON,
        json:encode(Result),
        Req
    ),
    {ok, Req1, State};
return_success_response(Req, #{~"tasks" := Tasks}, #{response_format := bash} = State) ->
    Bash = crafting:render_bash(Tasks),
    Req1 = cowboy_req:reply(
        200,
        #{~"content-type" => ~"text/plain"},
        Bash,
        Req
    ),
    {ok, Req1, State}.

handle_data_error(Req, Response, State) ->
    ?LOG(warning, "data error: ~p", [Response]),
    Req1 = cowboy_req:reply(
        422,
        ?CT_APP_JSON,
        json:encode(Response),
        Req
    ),
    {ok, Req1, State}.

handle_client_error(Req, Response, State) ->
    ?LOG(warning, "client error: ~p", [Response]),
    Req1 = cowboy_req:reply(
        400,
        ?CT_APP_JSON,
        json:encode(Response),
        Req
    ),
    {ok, Req1, State}.

format_errors(Es) when is_list(Es) ->
    [format_error(E) || E <- Es];
format_errors(E) ->
    format_error(E).

format_error({duplicate_task, Name}) ->
    #{
        type => ~"duplicate_task",
        name => Name
    };
format_error({missing_required_task, Name}) ->
    #{
        type => ~"missing_required_task",
        name => Name
    };
format_error(cyclic_dependency) ->
    #{
        type => ~"cyclic_dependency",
        message => ~"Cyclic dependency detected"
    }.

validate_json_structure(#{~"tasks" := Ts} = Job) when is_map(Job) ->
    is_list(Ts) andalso
        lists:all(
            fun
                (#{~"name" := N, ~"command" := C} = T) ->
                    is_binary(N) andalso
                        is_binary(C) andalso
                        lists:all(fun is_binary/1, maps:get(~"requires", T, []));
                (_) ->
                    false
            end,
            Ts
        );
validate_json_structure(_) ->
    false.

decode_job(Json) ->
    try
        Job = json:decode(Json),
        case validate_json_structure(Job) of
            true ->
                {ok, Job};
            false ->
                {error, malformed_job}
        end
    catch
        error:R ->
            {error, R}
    end.
