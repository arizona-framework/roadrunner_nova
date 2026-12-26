-module(roadrunner_nova_tests).

-include_lib("eunit/include/eunit.hrl").

ws_opts_without_options_test() ->
    ?assertEqual(#{headers => []}, roadrunner_nova:ws_opts(#{}, #{})).

ws_opts_maps_cowboy_options_test() ->
    Opts = #{idle_timeout => 1000, max_frame_size => 64, compress => true, active_n => 10},
    ?assertEqual(
        #{
            headers => [{~"set-cookie", ~"session_id=1"}],
            idle_timeout => 1000,
            max_frame_size => 64,
            max_message_size => 64,
            compress => true
        },
        roadrunner_nova:ws_opts(Opts, #{resp_cookies => #{~"session_id" => ~"session_id=1"}})
    ).

%% No cap, and one over Roadrunner's largest, are that largest.
ws_opts_unbounded_frames_test() ->
    Max = 16#7FFFFFFF,
    [
        ?assertEqual(
            #{headers => [], max_frame_size => Max, max_message_size => Max},
            roadrunner_nova:ws_opts(#{max_frame_size => Size}, #{})
        )
     || Size <- [infinity, 16#100000000]
    ].

%% A cap that is no size fails the upgrade instead of meaning no cap.
ws_opts_refuses_a_cap_that_is_no_size_test() ->
    [
        ?assertError(
            function_clause, roadrunner_nova:ws_opts(#{max_frame_size => Cap}, #{})
        )
     || Cap <- [undefined, ~"1000", 1000.0]
    ].
