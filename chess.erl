-module(chess).
-export([start/0, new_game/0, move/3, display/1, get_moves/2]).

-record(game, {
    board,
    turn = white,
    white_king = {7, 4},
    black_king = {0, 4},
    game_over = false
}).

start() ->
    Game = new_game(),
    display(Game),
    game_loop(Game).

new_game() ->
    Board = init_board(),
    #game{board = Board}.

init_board() ->
    #{
        %% Black pieces
        {0, 0} => {black, rook}, {0, 1} => {black, knight},
        {0, 2} => {black, bishop}, {0, 3} => {black, queen},
        {0, 4} => {black, king}, {0, 5} => {black, bishop},
        {0, 6} => {black, knight}, {0, 7} => {black, rook},
        {1, 0} => {black, pawn}, {1, 1} => {black, pawn},
        {1, 2} => {black, pawn}, {1, 3} => {black, pawn},
        {1, 4} => {black, pawn}, {1, 5} => {black, pawn},
        {1, 6} => {black, pawn}, {1, 7} => {black, pawn},
        
        %% White pieces
        {6, 0} => {white, pawn}, {6, 1} => {white, pawn},
        {6, 2} => {white, pawn}, {6, 3} => {white, pawn},
        {6, 4} => {white, pawn}, {6, 5} => {white, pawn},
        {6, 6} => {white, pawn}, {6, 7} => {white, pawn},
        {7, 0} => {white, rook}, {7, 1} => {white, knight},
        {7, 2} => {white, bishop}, {7, 3} => {white, queen},
        {7, 4} => {white, king}, {7, 5} => {white, bishop},
        {7, 6} => {white, knight}, {7, 7} => {white, rook}
    }.

display(#game{board = Board, turn = Turn}) ->
    io:format("~n  a b c d e f g h~n"),
    io:format("  ---------------~n"),
    display_rows(Board, 0),
    io:format("  ---------------~n"),
    io:format("Turn: ~p~n~n", [Turn]).

display_rows(_, 8) -> ok;
display_rows(Board, Row) ->
    io:format("~p|", [8 - Row]),
    display_cols(Board, Row, 0),
    io:format("|~n"),
    display_rows(Board, Row + 1).

display_cols(_, _, 8) -> ok;
display_cols(Board, Row, Col) ->
    Piece = case maps:get({Row, Col}, Board, empty) of
        empty -> " ";
        {white, pawn} -> "P";
        {white, rook} -> "R";
        {white, knight} -> "N";
        {white, bishop} -> "B";
        {white, queen} -> "Q";
        {white, king} -> "K";
        {black, pawn} -> "p";
        {black, rook} -> "r";
        {black, knight} -> "n";
        {black, bishop} -> "b";
        {black, queen} -> "q";
        {black, king} -> "k"
    end,
    io:format("~s ", [Piece]),
    display_cols(Board, Row, Col + 1).

%% Game loop
game_loop(#game{game_over = true} = Game) ->
    io:format("Game over!~n"),
    Game;
game_loop(Game) ->
    io:format("Enter move (e.g., 'e2 e4'): "),
    case io:get_line("") of
        eof -> Game;
        {error, _} -> game_loop(Game);
        Line ->
            case parse_move(string:trim(Line)) of
                {ok, From, To} ->
                    case move(Game, From, To) of
                        {ok, NewGame} ->
                            display(NewGame),
                            game_loop(NewGame);
                        {error, Reason} ->
                            io:format("Invalid move: ~p~n", [Reason]),
                            game_loop(Game)
                    end;
                error ->
                    io:format("Invalid input. Use format: e2 e4~n"),
                    game_loop(Game)
            end
    end.

parse_move(Move) ->
    case string:split(Move, " ", all) of
        [From, To] ->
            case {parse_square(From), parse_square(To)} of
                {{ok, F}, {ok, T}} -> {ok, F, T};
                _ -> error
            end;
        _ -> error
    end.

parse_square([Col, Row]) when Col >= $a, Col =< $h, Row >= $1, Row =< $8 ->
    {ok, {8 - (Row - $0), Col - $a}};
parse_square(_) -> error.

%% Make a move
move(#game{board = Board, turn = Turn} = Game, From, To) ->
    case maps:get(From, Board, empty) of
        empty -> {error, no_piece};
        {Color, Type} when Color =/= Turn -> {error, wrong_color};
        {Color, Type} ->
            case is_valid_move(Board, From, To, Color, Type) of
                true ->
                    NewBoard = maps:remove(From, Board),
                    NewBoard2 = maps:put(To, {Color, Type}, NewBoard),
                    NewTurn = case Turn of white -> black; black -> white end,
                    NewGame = Game#game{
                        board = NewBoard2,
                        turn = NewTurn
                    },
                    %% Update king position if king moved
                    FinalGame = case Type of
                        king when Color == white ->
                            NewGame#game{white_king = To};
                        king when Color == black ->
                            NewGame#game{black_king = To};
                        _ -> NewGame
                    end,
                    {ok, FinalGame};
                false -> {error, invalid_move}
            end
    end.

is_valid_move(Board, From, To, Color, Type) ->
    case maps:get(To, Board, empty) of
        {Color, _} -> false; %% Can't capture own piece
        _ ->
            in_bounds(To) andalso
            is_legal_move(Board, From, To, Type, Color)
    end.

in_bounds({Row, Col}) ->
    Row >= 0 andalso Row =< 7 andalso Col >= 0 andalso Col =< 7.

is_legal_move(Board, {FromR, FromC}, {ToR, ToC}, pawn, white) ->
    DR = ToR - FromR,
    DC = abs(ToC - FromC),
    case maps:get({ToR, ToC}, Board, empty) of
        empty when DC == 0, DR == -1 -> true;
        empty when DC == 0, DR == -2, FromR == 6 ->
            maps:get({FromR - 1, FromC}, Board, empty) == empty;
        {black, _} when DC == 1, DR == -1 -> true;
        _ -> false
    end;
is_legal_move(Board, {FromR, FromC}, {ToR, ToC}, pawn, black) ->
    DR = ToR - FromR,
    DC = abs(ToC - FromC),
    case maps:get({ToR, ToC}, Board, empty) of
        empty when DC == 0, DR == 1 -> true;
        empty when DC == 0, DR == 2, FromR == 1 ->
            maps:get({FromR + 1, FromC}, Board, empty) == empty;
        {white, _} when DC == 1, DR == 1 -> true;
        _ -> false
    end;
is_legal_move(Board, From, To, rook, _) ->
    is_straight_line(From, To) andalso is_path_clear(Board, From, To);
is_legal_move(Board, From, To, bishop, _) ->
    is_diagonal(From, To) andalso is_path_clear(Board, From, To);
is_legal_move(Board, From, To, queen, _) ->
    (is_straight_line(From, To) orelse is_diagonal(From, To)) andalso
    is_path_clear(Board, From, To);
is_legal_move(_, {FromR, FromC}, {ToR, ToC}, king, _) ->
    abs(ToR - FromR) =< 1 andalso abs(ToC - FromC) =< 1;
is_legal_move(_, {FromR, FromC}, {ToR, ToC}, knight, _) ->
    DR = abs(ToR - FromR),
    DC = abs(ToC - FromC),
    (DR == 2 andalso DC == 1) orelse (DR == 1 andalso DC == 2).

is_straight_line({R1, C1}, {R2, C2}) ->
    R1 == R2 orelse C1 == C2.

is_diagonal({R1, C1}, {R2, C2}) ->
    abs(R1 - R2) == abs(C1 - C2).

is_path_clear(Board, {FromR, FromC}, {ToR, ToC}) ->
    DR = sign(ToR - FromR),
    DC = sign(ToC - FromC),
    check_path(Board, {FromR + DR, FromC + DC}, {ToR, ToC}, {DR, DC}).

check_path(_, Pos, Pos, _) -> true;
check_path(Board, {R, C} = Pos, Target, {DR, DC} = Delta) ->
    case maps:get(Pos, Board, empty) of
        empty -> check_path(Board, {R + DR, C + DC}, Target, Delta);
        _ -> false
    end.

sign(X) when X > 0 -> 1;
sign(X) when X < 0 -> -1;
sign(0) -> 0.

get_moves(Game, Pos) ->
    #game{board = Board} = Game,
    case maps:get(Pos, Board, empty) of
        empty -> [];
        {Color, Type} ->
            AllSquares = [{R, C} || R <- lists:seq(0, 7), C <- lists:seq(0, 7)],
            lists:filter(fun(To) ->
                is_valid_move(Board, Pos, To, Color, Type)
            end, AllSquares)
    end.
