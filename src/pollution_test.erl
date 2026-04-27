-module(pollution_test).

-include_lib("eunit/include/eunit.hrl").

setup() ->
  pollution_server:start().

cleanup(_) ->
  pollution_server:stop().

add_station_test_() ->
  {setup, fun setup/0, fun cleanup/1,
    fun() ->
      [
        ?_assertNotMatch({error, _}, pollution_server:add_station("Stacja 1", {1,1})),
        ?_assertMatch({error, _}, pollution_server:add_station("Stacja 1", {1,1})),
        ?_assertMatch({error, _}, pollution_server:add_station("Stacja 1", {2,2})),
        ?_assertMatch({error, _}, pollution_server:add_station("Stacja 2", {1,1}))
      ]
    end}.

add_value_test_() ->
  {setup, fun setup/0, fun cleanup/1,
    fun() ->
      pollution_server:add_station("Stacja 1", {1,1}),
      Time = calendar:local_time(),

      [
        ?_assertNotMatch({error, _}, pollution_server:add_value("Stacja 1", Time, "PM10", 46.3)),
        ?_assertNotMatch({error, _}, pollution_server:add_value("Stacja 1", Time, "PM1", 46.3)),
        ?_assertNotMatch({error, _}, pollution_server:add_value("Stacja 1", {{2023,3,27},{11,16,9}}, "PM10", 46.3)),
        ?_assertNotMatch({error, _}, pollution_server:add_value({1,1}, Time, "PM10", 46.3))
      ]
    end}.

add_value_fail_test_() ->
  {setup, fun setup/0, fun cleanup/1,
    fun() ->
      pollution_server:add_station("Stacja 1", {1,1}),
      Time = calendar:local_time(),
      pollution_server:add_value("Stacja 1", Time, "PM10", 46.4),

      [
        ?_assertMatch({error, _}, pollution_server:add_value("Stacja 1", Time, "PM10", 46.3)),
        ?_assertMatch({error, _}, pollution_server:add_value({1,1}, Time, "PM10", 46.3))
      ]
    end}.

remove_value_test_() ->
  {setup, fun setup/0, fun cleanup/1,
    fun() ->
      pollution_server:add_station("Stacja 1", {1,1}),
      Time = {{2023,3,27},{11,16,10}},

      [
      ?assertEqual(ok, pollution_server:add_value("Stacja 1", Time, "PM10", 10)),
      ?assertEqual(10, pollution_server:get_one_value("Stacja 1", Time, "PM10")),
      ?assertEqual(ok, pollution_server:remove_value("Stacja 1", Time, "PM10")),
      ?assertMatch({error, _}, pollution_server:get_one_value("Stacja 1", Time, "PM10"))
      ]
    end}.

get_one_value_test_() ->
  {setup, fun setup/0, fun cleanup/1,
    fun() ->
      pollution_server:add_station("Stacja 1", {1,1}),
      Time = calendar:local_time(),
      pollution_server:add_value("Stacja 1", Time, "PM10", 46.3),

      [
        ?_assertMatch(46.3, pollution_server:get_one_value("Stacja 1", Time, "PM10")),
        ?_assertMatch(46.3, pollution_server:get_one_value({1,1}, Time, "PM10"))
      ]
    end}.

get_station_mean_test_() ->
  {setup, fun setup/0, fun cleanup/1,
    fun() ->
      pollution_server:add_station("Stacja 1", {1,1}),
      pollution_server:add_value("Stacja 1", {{2023,3,27},{11,16,10}}, "PM10", 10),
      pollution_server:add_value("Stacja 1", {{2023,3,27},{11,16,11}}, "PM10", 20),
      pollution_server:add_value("Stacja 1", {{2023,3,27},{11,16,12}}, "PM10", 10),

      [
        ?_assertMatch(15.0, pollution_server:get_station_mean("Stacja 1", "PM10")),
        ?_assertMatch(15.0, pollution_server:get_station_mean({1,1}, "PM10"))
      ]
    end}.

get_station_min_test_() ->
  {setup, fun setup/0, fun cleanup/1,
    fun() ->
      pollution_server:add_station("Stacja 1", {1,1}),
      pollution_server:add_station("Stacja 2", {2,2}),
      pollution_server:add_station("Stacja 3", {3,3}),

      pollution_server:add_value("Stacja 1", {{2023,3,27},{11,16,10}}, "PM10", 10),
      pollution_server:add_value("Stacja 2", {{2023,3,27},{11,16,11}}, "PM10", 20),
      pollution_server:add_value("Stacja 1", {{2023,3,27},{11,16,12}}, "PM10", 20),
      pollution_server:add_value("Stacja 2", {{2023,3,27},{11,16,13}}, "PM10", 8),

      [
        ?_assertMatch(10, pollution_server:get_station_min("Stacja 1", "PM10")),
        ?_assertMatch(8, pollution_server:get_station_min("Stacja 2", "PM10")),
        ?_assertMatch({error, _}, pollution_server:get_station_min("Stacja 3", "PM10"))
      ]
    end}.

get_daily_mean_test_() ->
  {setup, fun setup/0, fun cleanup/1,
    fun() ->
      pollution_server:add_station("Stacja 1", {1,1}),
      pollution_server:add_station("Stacja 2", {2,2}),
      pollution_server:add_station("Stacja 3", {3,3}),

      pollution_server:add_value("Stacja 1", {{2023,3,27},{11,16,10}}, "PM10", 10),
      pollution_server:add_value("Stacja 2", {{2023,3,27},{11,16,11}}, "PM10", 20),
      pollution_server:add_value("Stacja 1", {{2023,3,27},{11,16,12}}, "PM10", 10),
      pollution_server:add_value("Stacja 2", {{2023,3,27},{11,16,13}}, "PM10", 20),
      pollution_server:add_value("Stacja 3", {{2023,3,27},{11,16,18}}, "PM10", 1234),

      [
        ?_assertMatch(15.0, pollution_server:get_daily_mean("PM10", {2023,3,27}))
      ]
    end}.

get_area_mean_test_() ->
  {setup, fun setup/0, fun cleanup/1,
    fun() ->
      pollution_server:add_station("Stacja 1", {1,1}),
      pollution_server:add_station("Stacja 2", {2,2}),
      pollution_server:add_station("Stacja 3", {3,3}),

      pollution_server:add_value("Stacja 1", {{2023,3,27},{11,16,10}}, "PM10", 6),
      pollution_server:add_value("Stacja 1", {{2023,3,27},{11,16,10}}, "PM2", 3),
      pollution_server:add_value("Stacja 2", {{2023,3,28},{11,16,11}}, "PM10", 10),
      pollution_server:add_value("Stacja 3", {{2023,3,28},{11,16,11}}, "PM10", 2),

      [
        ?_assertMatch(6.0, pollution_server:get_area_mean("PM10", {0,0}, 5)),
        ?_assertMatch(3.0, pollution_server:get_area_mean("PM2", {1,1}, 2)),
        ?_assertMatch(6.0, pollution_server:get_area_mean("PM10", {0,0}, 2))
      ]
    end}.