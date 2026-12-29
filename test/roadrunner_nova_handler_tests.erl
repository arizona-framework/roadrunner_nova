-module(roadrunner_nova_handler_tests).

-include_lib("eunit/include/eunit.hrl").

%% `roadrunner_nova_handler:request/2` builds Nova's Cowboy-shaped request
%% map from a Roadrunner request; it reads the request only, so it runs on
%% hand-built Roadrunner requests.

rr(Overrides) ->
    maps:merge(
        #{
            method => ~"GET",
            target => ~"/a?x=1",
            path => ~"/a",
            version => {1, 1},
            scheme => http,
            peer => {{127, 0, 0, 1}, 5555},
            listener_name => nova_listener,
            headers => [{~"host", ~"Example.com:8080"}]
        },
        Overrides
    ).

request(Overrides) ->
    roadrunner_nova_handler:request(rr(Overrides), true).

fields_test() ->
    Req = request(#{}),
    ?assertMatch(
        #{
            nova_server := roadrunner_nova,
            roadrunner_compress := true,
            ref := nova_listener,
            method := ~"GET",
            version := 'HTTP/1.1',
            scheme := ~"http",
            host := ~"example.com",
            port := 8080,
            path := ~"/a",
            qs := ~"x=1",
            headers := #{~"host" := ~"Example.com:8080"},
            peer := {{127, 0, 0, 1}, 5555},
            sock := {{0, 0, 0, 0}, 0},
            cert := undefined,
            has_body := false,
            body_length := 0
        },
        Req
    ).

path_is_as_sent_test() ->
    Raw = ~"//%61/./b/",
    ?assertMatch(#{path := Raw}, request(#{target => Raw, path => Raw})).

versions_test() ->
    ?assertEqual(
        ['HTTP/1.0', 'HTTP/1.1', 'HTTP/2', 'HTTP/3'],
        [maps:get(version, request(#{version => V})) || V <- [{1, 0}, {1, 1}, {2, 0}, {3, 0}]]
    ).

no_peer_test() ->
    ?assertMatch(#{peer := {{0, 0, 0, 0}, 0}}, request(#{peer => undefined})).

%% As Cowboy reports a Unix socket's two ends.
unix_socket_test() ->
    ConnInfo = fun(sockname) -> {ok, {local, ~"/run/app.sock"}} end,
    [
        ?assertMatch(
            #{peer := {local, <<>>}, sock := {local, ~"/run/app.sock"}},
            request(#{peer => Peer, conn_info => ConnInfo})
        )
     || Peer <- [undefined, {local, <<>>}]
    ].

no_host_test() ->
    ?assertEqual(<<>>, maps:get(host, request(#{version => {1, 0}, headers => []}))).

repeated_headers_are_joined_test() ->
    Headers = [
        {~"host", ~"x"},
        {~"accept", ~"a"},
        {~"accept", ~"b"},
        {~"cookie", ~"c=1"},
        {~"cookie", ~"d=2"}
    ],
    ?assertMatch(
        #{~"accept" := ~"a, b", ~"cookie" := ~"c=1; d=2"},
        maps:get(headers, request(#{headers => Headers}))
    ).

connection_queries_test() ->
    Der = ~"der",
    ConnInfo = fun
        (sockname) -> {ok, {{10, 0, 0, 1}, 443}};
        (peercert) -> {ok, Der}
    end,
    Req = request(#{scheme => https, conn_info => ConnInfo}),
    ?assertMatch(#{sock := {{10, 0, 0, 1}, 443}, cert := Der, scheme := ~"https"}, Req).

no_peercert_test() ->
    ConnInfo = fun
        (sockname) -> {ok, {{10, 0, 0, 1}, 443}};
        (peercert) -> {error, no_peercert}
    end,
    ?assertMatch(#{cert := undefined}, request(#{scheme => https, conn_info => ConnInfo})).

body_length_test() ->
    Declared = request(#{
        headers => [{~"host", ~"x"}, {~"content-length", ~"5"}],
        body => ~"hello"
    }),
    ?assertMatch(#{has_body := true, body_length := 5}, Declared),
    Chunked = request(#{
        headers => [{~"host", ~"x"}, {~"transfer-encoding", ~"chunked"}],
        body => ~"hello"
    }),
    ?assertMatch(#{has_body := true, body_length := undefined}, Chunked).
