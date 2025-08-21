-module(crafting).

-export([sort_tasks/1, render_bash/1]).

-export_type([name/0, command/0, task/0, sorted_task/0, tasks/0, sorted_tasks/0]).

-type name() :: binary().
-type command() :: binary().

-type task() :: #{
    name := name(),
    command := command(),
    requires => [name()]
}.

-type sorted_task() :: #{
    name := name(),
    command := command()
}.

-type tasks() :: [task()].

-type sorted_tasks() :: [sorted_task()].

-spec sort_tasks(tasks()) -> {ok, sorted_tasks()} | {error, atom()} | {error, [term()]}.
sort_tasks(Tasks) when is_list(Tasks) ->
    case validate_tasks(Tasks) of
        ok ->
            run_topological_sort(Tasks);
        {error, Errors} ->
            {error, Errors}
    end;
sort_tasks(_) ->
    {error, malformed_job}.

-spec render_bash(sorted_tasks()) -> iolist().
render_bash(Tasks) when is_list(Tasks) ->
    [
        ~"#!/usr/bin/env bash\n",
        [[maps:get(~"command", T), "\n"] || T <- Tasks]
    ].

validate_tasks(Tasks) when is_list(Tasks) ->
    %% there should be no duplicate task names
    Counts = lists:foldl(
        fun(#{~"name" := N}, Acc) ->
            maps:update_with(N, fun(C) -> C + 1 end, 1, Acc)
        end,
        #{},
        Tasks
    ),
    Duplicates = [N || {N, C} <- maps:to_list(Counts), C > 1],

    %% finding missing requirements
    AllReqs = [
        R
     || T <- Tasks,
        R <- maps:get(~"requires", T, [])
    ],
    Missing = [R || R <- AllReqs, not maps:is_key(R, Counts)],

    Errors =
        [{duplicate_task, N} || N <- Duplicates] ++
            [{missing_required_task, R} || R <- Missing],

    case Errors of
        [] ->
            ok;
        _ ->
            {error, Errors}
    end.

%% Private functions
run_topological_sort(Tasks) ->
    G = digraph:new(),

    %% Creating map for quick access by task name
    TaskMap = #{maps:get(~"name", T) => T || T <- Tasks},

    %% Note: It's possible to do this in single pass, but for clarity

    %% Add vertices for each defined task.
    _ = [digraph:add_vertex(G, maps:get(~"name", T)) || T <- maps:values(TaskMap)],

    %% Add edges for each task's requirements.
    %% note: we're ignoring cyclic errors here as they'll be caugt by digraph_utils:topsort/1
    _ = [
        digraph:add_edge(G, R, maps:get(~"name", T))
     || T <- maps:values(TaskMap),
        R <- maps:get(~"requires", T, [])
    ],

    case digraph_utils:topsort(G) of
        false ->
            %% Clean up the graph
            digraph:delete(G),
            {error, cyclic_dependency};
        Sorted ->
            SortedTasks = [maps:remove(~"requires", maps:get(V, TaskMap)) || V <- Sorted],
            %% Clean up the graph
            digraph:delete(G),
            {ok, SortedTasks}
    end.

%% Test cases

-ifdef(TEST).
-include_lib("eunit/include/eunit.hrl").
sort_tasks_test() ->
    Tasks =
        two_valid_tasks(),
    Expected = [
        #{
            ~"name" => ~"task2",
            ~"command" => ~"echo 'Task 2'"
        },
        #{
            ~"name" => ~"task1",
            ~"command" => ~"echo 'Task 1'"
        }
    ],
    {ok, Sorted} = sort_tasks(Tasks),
    ?assertEqual(Expected, Sorted).

duplicate_tasks_test() ->
    Tasks = [
        #{
            ~"name" => ~"task1",
            ~"command" => ~"echo 'Task 1'"
        },
        #{
            ~"name" => ~"task1",
            ~"command" => ~"echo 'Task 1 again'"
        }
    ],
    ?assertEqual(
        {error, [{duplicate_task, ~"task1"}]},
        sort_tasks(Tasks)
    ).

cyclic_dependency_test() ->
    Tasks = [
        #{
            ~"name" => ~"task1",
            ~"command" => ~"echo 'Task 1'",
            ~"requires" => [~"task2"]
        },
        #{
            ~"name" => ~"task2",
            ~"command" => ~"echo 'Task 2'",
            ~"requires" => [~"task1"]
        }
    ],
    ?assertEqual(
        {error, cyclic_dependency},
        sort_tasks(Tasks)
    ).

missing_requrement_test() ->
    Tasks = [
        #{
            ~"name" => ~"task1",
            ~"command" => ~"echo 'Task 1'",
            ~"requires" => [~"task2"]
        }
    ],
    ?assertEqual(
        {error, [{missing_required_task, ~"task2"}]},
        sort_tasks(Tasks)
    ).

render_bash_test() ->
    Tasks = two_valid_tasks(),
    Expected = [
        "#!/usr/bin/env bash\n",
        "echo 'Task 2'\n",
        "echo 'Task 1'\n"
    ],
    {ok, Sorted} = sort_tasks(Tasks),
    Result = iolist_to_binary(render_bash(Sorted)),
    ExpectedBin = iolist_to_binary(Expected),
    ?assertEqual(ExpectedBin, Result).

%% Test helpers
two_valid_tasks() ->
    [
        #{
            ~"name" => ~"task1",
            ~"command" => ~"echo 'Task 1'",
            ~"requires" => [~"task2"]
        },
        #{
            ~"name" => ~"task2",
            ~"command" => ~"echo 'Task 2'"
        }
    ].

-endif.
