CLASS lcx_film DEFINITION INHERITING FROM cx_static_check FINAL CREATE PUBLIC.
ENDCLASS.


CLASS lcx_film IMPLEMENTATION.
ENDCLASS.


"! Arithmetic for everything that has a place and moves. The others inherit from it
"! for one reason only: plus( ) reads better than lcl_space=>plus( ).
CLASS lcl_space DEFINITION ABSTRACT.
  PUBLIC SECTION.
    TYPES:
      "! Metres: to the right, up, towards the spectator
      BEGIN OF ty_vector,
        x TYPE f,
        y TYPE f,
        z TYPE f,
      END OF ty_vector,
      ty_numbers TYPE STANDARD TABLE OF f WITH EMPTY KEY.

  PROTECTED SECTION.
    CONSTANTS:
      half TYPE f VALUE '0.5',
      pi   TYPE f VALUE '3.141592653589793'.

    CLASS-METHODS plus
      IMPORTING
        a             TYPE ty_vector
        b             TYPE ty_vector
      RETURNING
        VALUE(result) TYPE ty_vector.

    CLASS-METHODS minus
      IMPORTING
        a             TYPE ty_vector
        b             TYPE ty_vector
      RETURNING
        VALUE(result) TYPE ty_vector.

    CLASS-METHODS scaled
      IMPORTING
        a             TYPE ty_vector
        by            TYPE f
      RETURNING
        VALUE(result) TYPE ty_vector.

    CLASS-METHODS size
      IMPORTING
        a             TYPE ty_vector
      RETURNING
        VALUE(result) TYPE f.

    "! Same direction, one metre long
    CLASS-METHODS unit
      IMPORTING
        a             TYPE ty_vector
      RETURNING
        VALUE(result) TYPE ty_vector.

    "! From a (share 0) to b (share 1)
    CLASS-METHODS mix
      IMPORTING
        a             TYPE f
        b             TYPE f
        share         TYPE f
      RETURNING
        VALUE(result) TYPE f.

    CLASS-METHODS mix_vectors
      IMPORTING
        a             TYPE ty_vector
        b             TYPE ty_vector
        share         TYPE f
      RETURNING
        VALUE(result) TYPE ty_vector.

    CLASS-METHODS limited
      IMPORTING
        value         TYPE f
        low           TYPE f
        high          TYPE f
      RETURNING
        VALUE(result) TYPE f.

    "! 0 before, 1 after, and no corner on the way
    CLASS-METHODS ease
      IMPORTING
        from          TYPE f
        till          TYPE f
        time          TYPE f
      RETURNING
        VALUE(result) TYPE f.

    "! Comes, stays, and goes again
    CLASS-METHODS visit
      IMPORTING
        comes         TYPE f
        there         TYPE f
        goes          TYPE f
        gone          TYPE f
        time          TYPE f
      RETURNING
        VALUE(result) TYPE f.

    "! Whole number next to the value, halves go up. This is how a browser rounds,
    "! ABAP alone would send -0.5 the other way.
    CLASS-METHODS nearest
      IMPORTING
        value         TYPE f
      RETURNING
        VALUE(result) TYPE i.
ENDCLASS.


CLASS lcl_space IMPLEMENTATION.

  METHOD plus.
    result = VALUE #( x = a-x + b-x
                      y = a-y + b-y
                      z = a-z + b-z ).
  ENDMETHOD.


  METHOD minus.
    result = VALUE #( x = a-x - b-x
                      y = a-y - b-y
                      z = a-z - b-z ).
  ENDMETHOD.


  METHOD scaled.
    result = VALUE #( x = a-x * by
                      y = a-y * by
                      z = a-z * by ).
  ENDMETHOD.


  METHOD size.
    result = sqrt( a-x * a-x + a-y * a-y + a-z * a-z ).
  ENDMETHOD.


  METHOD unit.
    DATA(length) = size( a ).
    IF length = 0.
      length = 1.
    ENDIF.
    result = VALUE #( x = a-x / length
                      y = a-y / length
                      z = a-z / length ).
  ENDMETHOD.


  METHOD mix.
    result = a + ( b - a ) * share.
  ENDMETHOD.


  METHOD mix_vectors.
    result = VALUE #( x = a-x + ( b-x - a-x ) * share
                      y = a-y + ( b-y - a-y ) * share
                      z = a-z + ( b-z - a-z ) * share ).
  ENDMETHOD.


  METHOD limited.
    result = value.
    IF value < low.
      result = low.
    ELSEIF value > high.
      result = high.
    ENDIF.
  ENDMETHOD.


  METHOD ease.
    DATA(k) = limited( value = ( time - from ) / ( till - from )
                       low   = 0
                       high  = 1 ).
    result = k * k * k * ( k * ( k * 6 - 15 ) + 10 ).
  ENDMETHOD.


  METHOD visit.
    result = ease( from = comes
                   till = there
                   time = time )
           * ( 1 - ease( from = goes
                         till = gone
                         time = time ) ).
  ENDMETHOD.


  METHOD nearest.
    result = floor( value + half ).
  ENDMETHOD.

ENDCLASS.


"! Own random numbers: the film has to be the same on every machine
CLASS lcl_dice DEFINITION FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    METHODS constructor
      IMPORTING
        seed TYPE i.

    "! @parameter result | At least 0, less than 1
    METHODS roll
      RETURNING
        VALUE(result) TYPE f.

  PRIVATE SECTION.
    CONSTANTS:
      all_words  TYPE int8 VALUE 4294967296,
      half_words TYPE int8 VALUE 65536,
      golden     TYPE int8 VALUE 2654435769,
      first      TYPE int8 VALUE 569420461,
      second     TYPE int8 VALUE 1935289751.

    TYPES ty_bits TYPE x LENGTH 4.

    "! A number of 32 bits without a sign
    DATA word TYPE int8.

    "! value XOR ( value shifted to the right )
    METHODS stirred
      IMPORTING
        value         TYPE int8
        shift         TYPE int8
      RETURNING
        VALUE(result) TYPE int8.

    "! The lower 32 bits of the product
    METHODS product
      IMPORTING
        a             TYPE int8
        b             TYPE int8
      RETURNING
        VALUE(result) TYPE int8.
ENDCLASS.


CLASS lcl_dice IMPLEMENTATION.

  METHOD constructor.
    word = seed.
  ENDMETHOD.


  METHOD roll.
    word = ( word + golden ) MOD all_words.
    DATA(stirred) = product( a = stirred( value = word
                                          shift = half_words )
                             b = first ).
    stirred = product( a = stirred( value = stirred
                                    shift = half_words / 2 )
                       b = second ).
    stirred = stirred( value = stirred
                       shift = half_words / 2 ).
    result = CONV f( stirred ) / all_words.
  ENDMETHOD.


  METHOD stirred.
    DATA(bits) = CONV ty_bits( value ).
    DATA(shifted) = CONV ty_bits( value DIV shift ).
    bits = bits BIT-XOR shifted.
    result = bits.
  ENDMETHOD.


  METHOD product.
    " 64 bits are too much for a number with a sign, so one half after the other
    DATA(high) = ( a DIV half_words * b ) MOD half_words.
    DATA(low) = a MOD half_words * b.
    result = ( high * half_words + low ) MOD all_words.
  ENDMETHOD.

ENDCLASS.


"! Soft mountains and valleys everywhere in space, between -1 and 1
CLASS lcl_noise DEFINITION INHERITING FROM lcl_space FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    METHODS constructor.

    METHODS at
      IMPORTING
        x             TYPE f
        y             TYPE f
        z             TYPE f
      RETURNING
        VALUE(result) TYPE f.

  PRIVATE SECTION.
    CONSTANTS edge TYPE i VALUE 256.

    "! The rows 1 to 256 in any order, and the same once more behind it
    DATA order TYPE STANDARD TABLE OF i WITH EMPTY KEY.
    DATA heights TYPE ty_numbers.

    METHODS fade
      IMPORTING
        k             TYPE f
      RETURNING
        VALUE(result) TYPE f.

    "! Value inside the square ( column, row ) of one layer
    METHODS layer
      IMPORTING
        column        TYPE i
        row           TYPE i
        layer         TYPE i
        right         TYPE f
        up            TYPE f
      RETURNING
        VALUE(result) TYPE f.
ENDCLASS.


CLASS lcl_noise IMPLEMENTATION.

  METHOD constructor.
    super->constructor( ).
    DATA(dice) = NEW lcl_dice( 77 ).

    DO edge TIMES.
      APPEND sy-index TO order.
      APPEND dice->roll( ) * 2 - 1 TO heights.
    ENDDO.

    DATA(last) = edge.
    WHILE last > 1.
      DATA(other) = CONV i( floor( dice->roll( ) * last ) ) + 1.
      DATA(kept) = order[ last ].
      order[ last ] = order[ other ].
      order[ other ] = kept.
      last = last - 1.
    ENDWHILE.

    DATA(again) = order.
    APPEND LINES OF again TO order.
  ENDMETHOD.


  METHOD at.
    DATA(column) = CONV i( floor( x ) ).
    DATA(row) = CONV i( floor( y ) ).
    DATA(below) = CONV i( floor( z ) ).
    DATA(right) = fade( x - column ).
    DATA(up) = fade( y - row ).

    DATA(near) = layer( column = column MOD edge
                        row    = row MOD edge
                        layer  = below MOD edge
                        right  = right
                        up     = up ).
    DATA(far) = layer( column = column MOD edge
                       row    = row MOD edge
                       layer  = ( below + 1 ) MOD edge
                       right  = right
                       up     = up ).
    result = near + ( far - near ) * fade( z - below ).
  ENDMETHOD.


  METHOD fade.
    result = k * k * k * ( k * ( k * 6 - 15 ) + 10 ).
  ENDMETHOD.


  METHOD layer.
    DATA(next_row) = ( row + 1 ) MOD edge.
    DATA(this) = order[ column + 1 ].
    DATA(next) = order[ ( column + 1 ) MOD edge + 1 ].

    DATA(low) = heights[ order[ order[ this + row ] + layer ] ].
    low = low + ( heights[ order[ order[ next + row ] + layer ] ] - low ) * right.
    DATA(high) = heights[ order[ order[ this + next_row ] + layer ] ].
    high = high + ( heights[ order[ order[ next + next_row ] + layer ] ] - high ) * right.

    result = low + ( high - low ) * up.
  ENDMETHOD.

ENDCLASS.


"! Smooth curve through keys. It never swings beyond its keys.
CLASS lcl_curve DEFINITION INHERITING FROM lcl_space FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES:
      "! A curve of single numbers only uses x
      BEGIN OF ty_key,
        at TYPE f,
        x  TYPE f,
        y  TYPE f,
        z  TYPE f,
      END OF ty_key,
      ty_keys TYPE STANDARD TABLE OF ty_key WITH EMPTY KEY.

    "! @parameter keys | At least two, in the order of time
    METHODS constructor
      IMPORTING
        keys TYPE ty_keys.

    METHODS place
      IMPORTING
        time          TYPE f
      RETURNING
        VALUE(result) TYPE ty_vector.

    METHODS value
      IMPORTING
        time          TYPE f
      RETURNING
        VALUE(result) TYPE f.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_knot,
        at    TYPE f,
        place TYPE ty_vector,
        slope TYPE ty_vector,
      END OF ty_knot,
      ty_knots TYPE STANDARD TABLE OF ty_knot WITH EMPTY KEY.

    TYPES:
      "! How much each end of a piece counts, with its place and with its slope
      BEGIN OF ty_shares,
        piece       TYPE i,
        start       TYPE f,
        start_slope TYPE f,
        end         TYPE f,
        end_slope   TYPE f,
      END OF ty_shares.

    DATA knots TYPE ty_knots.

    METHODS slope
      IMPORTING
        before        TYPE f
        after         TYPE f
      RETURNING
        VALUE(result) TYPE f.

    METHODS shares
      IMPORTING
        time          TYPE f
      RETURNING
        VALUE(result) TYPE ty_shares.
ENDCLASS.


CLASS lcl_curve IMPLEMENTATION.

  METHOD constructor.
    super->constructor( ).
    knots = VALUE #( FOR key IN keys
                     ( at    = key-at
                       place = VALUE #( x = key-x
                                        y = key-y
                                        z = key-z ) ) ).

    " It stands still at both ends, and wherever it turns around
    LOOP AT knots ASSIGNING FIELD-SYMBOL(<knot>) FROM 2 TO lines( knots ) - 1.
      DATA(index) = sy-tabix.
      DATA(before) = knots[ index - 1 ].
      DATA(after) = knots[ index + 1 ].
      DATA(rise) = minus( a = <knot>-place b = before-place ).
      DATA(climb) = minus( a = after-place b = <knot>-place ).
      DATA(came) = <knot>-at - before-at.
      DATA(goes) = after-at - <knot>-at.
      <knot>-slope = VALUE #( x = slope( before = rise-x / came
                                         after  = climb-x / goes )
                              y = slope( before = rise-y / came
                                         after  = climb-y / goes )
                              z = slope( before = rise-z / came
                                         after  = climb-z / goes ) ).
    ENDLOOP.
  ENDMETHOD.


  METHOD slope.
    IF before * after > 0.
      result = 2 * before * after / ( before + after ).
    ENDIF.
  ENDMETHOD.


  METHOD shares.
    DATA(first) = knots[ 1 ].
    DATA(last) = knots[ lines( knots ) ].
    IF time <= first-at.
      result = VALUE #( piece = 1
                        start = 1 ).
      RETURN.
    ELSEIF time >= last-at.
      result = VALUE #( piece = lines( knots ) - 1
                        end   = 1 ).
      RETURN.
    ENDIF.

    result-piece = 1.
    WHILE knots[ result-piece + 1 ]-at < time.
      result-piece = result-piece + 1.
    ENDWHILE.

    DATA(start) = knots[ result-piece ]-at.
    DATA(long) = knots[ result-piece + 1 ]-at - start.
    DATA(k) = ( time - start ) / long.
    DATA(k2) = k * k.
    DATA(k3) = k2 * k.
    result-start = 2 * k3 - 3 * k2 + 1.
    result-start_slope = ( k3 - 2 * k2 + k ) * long.
    result-end = 3 * k2 - 2 * k3.
    result-end_slope = ( k3 - k2 ) * long.
  ENDMETHOD.


  METHOD place.
    DATA(share) = shares( time ).
    ASSIGN knots[ share-piece ] TO FIELD-SYMBOL(<start>).
    ASSIGN knots[ share-piece + 1 ] TO FIELD-SYMBOL(<end>).
    result = VALUE #(
      x = share-start * <start>-place-x + share-start_slope * <start>-slope-x
        + share-end * <end>-place-x + share-end_slope * <end>-slope-x
      y = share-start * <start>-place-y + share-start_slope * <start>-slope-y
        + share-end * <end>-place-y + share-end_slope * <end>-slope-y
      z = share-start * <start>-place-z + share-start_slope * <start>-slope-z
        + share-end * <end>-place-z + share-end_slope * <end>-slope-z ).
  ENDMETHOD.


  METHOD value.
    DATA(share) = shares( time ).
    ASSIGN knots[ share-piece ] TO FIELD-SYMBOL(<start>).
    ASSIGN knots[ share-piece + 1 ] TO FIELD-SYMBOL(<end>).
    result = share-start * <start>-place-x + share-start_slope * <start>-slope-x
           + share-end * <end>-place-x + share-end_slope * <end>-slope-x.
  ENDMETHOD.

ENDCLASS.


"! Writes what the browser reads
CLASS lcl_json DEFINITION INHERITING FROM lcl_space FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_member,
        name  TYPE string,
        value TYPE string,
      END OF ty_member,
      ty_members TYPE STANDARD TABLE OF ty_member WITH EMPTY KEY.

    CLASS-METHODS object
      IMPORTING
        members       TYPE ty_members
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS list
      IMPORTING
        items         TYPE string_table
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS text
      IMPORTING
        value         TYPE string
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS number
      IMPORTING
        value         TYPE f
        decimals      TYPE i DEFAULT 5
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS numbers
      IMPORTING
        values        TYPE ty_numbers
        decimals      TYPE i DEFAULT 5
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS vector
      IMPORTING
        value         TYPE ty_vector
        decimals      TYPE i DEFAULT 5
      RETURNING
        VALUE(result) TYPE string.
ENDCLASS.


CLASS lcl_json IMPLEMENTATION.

  METHOD object.
    DATA(pairs) = VALUE string_table( FOR member IN members
                                      ( |{ text( member-name ) }:{ member-value }| ) ).
    result = |\{{ concat_lines_of( table = pairs
                                   sep   = `,` ) }\}|.
  ENDMETHOD.


  METHOD list.
    result = |[{ concat_lines_of( table = items
                                  sep   = `,` ) }]|.
  ENDMETHOD.


  METHOD text.
    result = |"{ escape( val    = value
                         format = cl_abap_format=>e_json_string ) }"|.
  ENDMETHOD.


  METHOD number.
    " By hand, because no two systems write a floating point number the same way
    DATA(scale) = ipow( base = 10
                        exp  = decimals ).
    DATA(scaled) = CONV int8( floor( value * scale + half ) ).
    DATA(digits) = abs( scaled ).
    result = |{ digits DIV scale }|.
    IF digits MOD scale <> 0.
      DATA(tail) = |{ digits MOD scale WIDTH = decimals ALIGN = RIGHT PAD = '0' }|.
      result = |{ result }.{ shift_right( val = tail
                                          sub = `0` ) }|.
    ENDIF.
    IF scaled < 0.
      result = |-{ result }|.
    ENDIF.
  ENDMETHOD.


  METHOD numbers.
    result = list( VALUE #( FOR value IN values
                            ( number( value    = value
                                      decimals = decimals ) ) ) ).
  ENDMETHOD.


  METHOD vector.
    result = numbers( values   = VALUE #( ( value-x ) ( value-y ) ( value-z ) )
                      decimals = decimals ).
  ENDMETHOD.

ENDCLASS.


"! What one section leaves to the next. It travels through the browser as a text,
"! so nothing in it is trusted when it comes back.
CLASS lcl_memory DEFINITION INHERITING FROM lcl_space FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    "! @parameter size | How many numbers have to be in the text
    METHODS learn
      IMPORTING
        text TYPE string
        size TYPE i
      RAISING
        lcx_film.

    METHODS keep
      IMPORTING
        value TYPE f.

    METHODS keep_vector
      IMPORTING
        value TYPE ty_vector.

    "! The next number, in the order in which they were kept
    METHODS recall
      IMPORTING
        low           TYPE f
        high          TYPE f
      RETURNING
        VALUE(result) TYPE f
      RAISING
        lcx_film.

    "! @parameter reach | No part of the vector may be larger
    METHODS recall_vector
      IMPORTING
        reach         TYPE f
      RETURNING
        VALUE(result) TYPE ty_vector
      RAISING
        lcx_film.

    METHODS as_text
      RETURNING
        VALUE(result) TYPE string.

  PRIVATE SECTION.
    CONSTANTS:
      "! A number is eight bytes, two characters each
      width     TYPE i VALUE 16,
      "! Two to the power of fifty: fine enough that nothing gets lost
      fineness  TYPE f VALUE '1125899906842624'.

    TYPES ty_bytes TYPE x LENGTH 8.

    DATA parts TYPE string_table.
    DATA text TYPE string.
    DATA offset TYPE i.
ENDCLASS.


CLASS lcl_memory IMPLEMENTATION.

  METHOD learn.
    IF strlen( text ) <> size * width OR text CN `0123456789ABCDEF`.
      RAISE EXCEPTION NEW lcx_film( ).
    ENDIF.
    me->text = text.
  ENDMETHOD.


  METHOD keep.
    DATA(rounded) = CONV int8( value * fineness ).
    APPEND |{ CONV ty_bytes( rounded ) }| TO parts.
  ENDMETHOD.


  METHOD keep_vector.
    keep( value-x ).
    keep( value-y ).
    keep( value-z ).
  ENDMETHOD.


  METHOD recall.
    IF offset >= strlen( text ).
      RAISE EXCEPTION NEW lcx_film( ).
    ENDIF.
    DATA(bytes) = CONV ty_bytes( substring( val = text
                                            off = offset
                                            len = width ) ).
    offset = offset + width.
    result = CONV int8( bytes ) / fineness.
    IF result NOT BETWEEN low AND high.
      RAISE EXCEPTION NEW lcx_film( ).
    ENDIF.
  ENDMETHOD.


  METHOD recall_vector.
    result-x = recall( low  = - reach
                       high = reach ).
    result-y = recall( low  = - reach
                       high = reach ).
    result-z = recall( low  = - reach
                       high = reach ).
  ENDMETHOD.


  METHOD as_text.
    result = concat_lines_of( parts ).
  ENDMETHOD.

ENDCLASS.


"! What happens when. The table of the topics is the one place that directs the
"! film: whoever changes a line there changes the sky, the way and the music.
CLASS lcl_screenplay DEFINITION INHERITING FROM lcl_space FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CONSTANTS:
      "! Seconds of film
      duration TYPE i VALUE 109,
      "! Places of the camera per second
      ticks    TYPE i VALUE 20.

    CONSTANTS:
      "! What the swarm can do about a topic. Every effect belongs to one topic,
      "! only a wave may come more than once.
      BEGIN OF effect,
        wave      TYPE string VALUE `wave`,
        scouting  TYPE string VALUE `scouting`,
        guarding  TYPE string VALUE `guarding`,
        parting   TYPE string VALUE `parting`,
        braiding  TYPE string VALUE `braiding`,
        stepping  TYPE string VALUE `stepping`,
        tiling    TYPE string VALUE `tiling`,
        breeze    TYPE string VALUE `breeze`,
        cloning   TYPE string VALUE `cloning`,
        renaming  TYPE string VALUE `renaming`,
        starlight TYPE string VALUE `starlight`,
        migration TYPE string VALUE `migration`,
        greeting  TYPE string VALUE `greeting`,
      END OF effect.

    TYPES ty_notes TYPE STANDARD TABLE OF i WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_topic,
        at       TYPE f,
        "! Without a name it is only a movement of the swarm
        name     TYPE string,
        effect   TYPE string,
        "! The three notes on the piano that announce it
        notes    TYPE ty_notes,
        "! Where its sign stands in the water when we come by, "lead" seconds after
        "! the start: metres to the side and ahead. Nothing ahead, no sign.
        side     TYPE f,
        ahead    TYPE f,
        lead     TYPE f,
        "! A sign may show another name first
        formerly TYPE string,
      END OF ty_topic,
      ty_topics TYPE STANDARD TABLE OF ty_topic WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_span,
        from TYPE f,
        till TYPE f,
      END OF ty_span.

    TYPES:
      "! A light that runs through the swarm: from where, metres per second, how bright
      BEGIN OF ty_wave,
        at    TYPE f,
        from  TYPE ty_vector,
        speed TYPE f,
        power TYPE f,
      END OF ty_wave,
      ty_waves TYPE STANDARD TABLE OF ty_wave WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_moments,
        "! Small troops go ahead on their own and come back
        scouts TYPE ty_span,
        "! Everybody stays close
        guard  TYPE ty_span,
        "! True or false: two halves
        part   TYPE ty_span,
        "! Two strands, wound around each other
        braid  TYPE ty_span,
        "! Four steps; the third one fails and starts again
        steps  TYPE ty_span,
        "! Lights up in tiles, like a screen
        tiles  TYPE ty_span,
        "! The front of the wind arrives
        gust   TYPE f,
        "! A small copy of the swarm flies on its own
        copy   TYPE ty_span,
        "! A sign gets its new name
        flip   TYPE f,
        stars  TYPE ty_span,
        "! The camera flies into the swarm, is inside, reads the code, leaves and is far away again
        dive   TYPE f,
        inside TYPE f,
        land   TYPE f,
        read   TYPE f,
        leave  TYPE f,
        wide   TYPE f,
        "! The swarm leaves, and its way writes the number
        spool  TYPE f,
      END OF ty_moments.

    CLASS-DATA topics TYPE ty_topics READ-ONLY.
    CLASS-DATA greeting TYPE ty_topic READ-ONLY.
    CLASS-DATA waves TYPE ty_waves READ-ONLY.
    CLASS-DATA moments TYPE ty_moments READ-ONLY.

    "! The swarm has its own clock. It nearly stops while we read.
    CLASS-DATA pace TYPE REF TO lcl_curve READ-ONLY.

    CLASS-METHODS class_constructor.

    "! @parameter result | Second of the film
    CLASS-METHODS second
      IMPORTING
        tick          TYPE i
      RETURNING
        VALUE(result) TYPE f.

  PRIVATE SECTION.
    CLASS-METHODS write_topics.
    CLASS-METHODS set_moments.
    CLASS-METHODS set_waves.

    "! @parameter result | Long after the end if nobody has the effect
    CLASS-METHODS start_of
      IMPORTING
        effect        TYPE string
      RETURNING
        VALUE(result) TYPE f.

    CLASS-METHODS span
      IMPORTING
        effect        TYPE string
        from          TYPE f
        till          TYPE f
      RETURNING
        VALUE(result) TYPE ty_span.
ENDCLASS.


CLASS lcl_screenplay IMPLEMENTATION.

  METHOD class_constructor.
    pace = NEW #( VALUE #( ( at = 0        x = 1 )
                           ( at = 51       x = 1 )
                           ( at = '57.8'   x = '0.08' )
                           ( at = '67.2'   x = '0.07' )
                           ( at = '69.2'   x = '0.45' )
                           ( at = '73.6'   x = 1 )
                           ( at = duration x = 1 ) ) ).
    write_topics( ).
    set_moments( ).
    set_waves( ).
  ENDMETHOD.


  METHOD write_topics.
    topics = VALUE #(
      ( at = 4  name = `ABAP in VS Code + MCP`  effect = effect-wave
        notes = VALUE #( ( 69 ) ( 74 ) ( 76 ) ) side = -66 ahead = -88 lead = 3 )
      ( at = 8  name = `Vibing Steampunk`       effect = effect-scouting
        notes = VALUE #( ( 71 ) ( 74 ) ( 78 ) ) side = 60  ahead = -84 lead = 3 )
      ( at = 12 name = `ARC-1`                  effect = effect-guarding
        notes = VALUE #( ( 71 ) ( 76 ) ( 78 ) ) side = -36 ahead = -88 lead = '2.8' )
      ( at = 16 name = `stryker-abap`           effect = effect-parting
        notes = VALUE #( ( 69 ) ( 74 ) ( 78 ) ) side = 48  ahead = -84 lead = '0.4' )
      ( at = 21 name = `CAP 10`                 effect = effect-braiding
        notes = VALUE #( ( 69 ) ( 76 ) ( 78 ) ) side = -56 ahead = -88 lead = 3 )
      ( at = 26 name = `ABAP Processing Center` effect = effect-stepping
        notes = VALUE #( ( 69 ) ( 74 ) ( 78 ) ) side = 37  ahead = -88 lead = 4 )
      ( at = 31 name = `Off-Stack ABAP`         effect = effect-wave
        notes = VALUE #( ( 71 ) ( 74 ) ( 76 ) ) side = -61 ahead = -92 lead = 3 )
      ( at = 35 name = `abap2UI5`               effect = effect-tiling
        notes = VALUE #( ( 74 ) ( 78 ) ( 81 ) ) side = 52  ahead = -74 lead = 2 )
      ( at = 38 name = `Clean Core Measurement` effect = effect-breeze
        notes = VALUE #( ( 71 ) ( 76 ) ( 81 ) ) side = -46 ahead = -68 lead = '0.2' )
      ( at = 73 name = `Open Steamgate`         effect = effect-cloning
        notes = VALUE #( ( 69 ) ( 74 ) ( 78 ) ) side = 52  ahead = -88 lead = 3 )
      ( at = 77 name = `Business AI Platform`   effect = effect-renaming formerly = `SAP BTP`
        notes = VALUE #( ( 71 ) ( 74 ) ( 76 ) ) side = -83 ahead = -88 lead = '2.6' )
      ( at = 80 name = `abapGit > 2000 Stars`   effect = effect-starlight
        notes = VALUE #( ( 74 ) ( 78 ) ( 83 ) ) side = 34  ahead = -92 lead = '2.6' )
      ( at = 82 name = `ECC 2027`               effect = effect-migration
        notes = VALUE #( ( 69 ) ( 74 ) ( 81 ) ) side = -52 ahead = -78 lead = '0.6' ) ).

    greeting = VALUE #( at     = 100
                        name   = `Happy New Year, SAP Community`
                        effect = effect-greeting ).
  ENDMETHOD.


  METHOD set_moments.
    moments = VALUE #(
      scouts = span( effect = effect-scouting
                     from   = '2.5'
                     till   = '6.5' )
      guard  = span( effect = effect-guarding
                     from   = '1.6'
                     till   = '5.2' )
      part   = span( effect = effect-parting
                     from   = '1.9'
                     till   = '7.1' )
      braid  = span( effect = effect-braiding
                     from   = '1.7'
                     till   = '6.8' )
      steps  = span( effect = effect-stepping
                     from   = '1.5'
                     till   = '6.8' )
      tiles  = span( effect = effect-tiling
                     from   = '1.3'
                     till   = '5.0' )
      gust   = start_of( effect-breeze ) + '2.2'
      copy   = span( effect = effect-cloning
                     from   = '2.4'
                     till   = '9.6' )
      flip   = start_of( effect-renaming ) + '1.8'
      stars  = span( effect = effect-starlight
                     from   = '1.2'
                     till   = '6.7' )
      dive   = '47.2'
      inside = '57.2'
      land   = '57.4'
      read   = '60.7'
      leave  = '67.4'
      wide   = '75.6'
      spool  = start_of( effect-migration ) + '2.6' ).
  ENDMETHOD.


  METHOD set_waves.
    " Slow and bright looks as strong as fast and dim
    DATA(manners) = VALUE ty_waves( ( from = VALUE #( x = -44 y = -14 z = 10 ) speed = 30 power = '0.6' )
                                    ( from = VALUE #( x = -26 y = -18 z = 12 ) speed = 23 power = '1.8' ) ).

    LOOP AT topics INTO DATA(topic) WHERE effect = effect-wave.
      DATA(wave) = manners[ lines( waves ) MOD lines( manners ) + 1 ].
      wave-at = topic-at + 3.
      APPEND wave TO waves.
    ENDLOOP.
  ENDMETHOD.


  METHOD start_of.
    result = VALUE #( topics[ effect = effect ]-at DEFAULT 2 * duration ).
  ENDMETHOD.


  METHOD span.
    DATA(start) = start_of( effect ).
    result = VALUE #( from = start + from
                      till = start + till ).
  ENDMETHOD.


  METHOD second.
    result = CONV f( tick ) / ticks.
  ENDMETHOD.

ENDCLASS.


"! The swarm is going somewhere. Everything else is told as seen by someone who
"! flies along; the way is the distance covered over the flat. The wind nearly
"! stops it, then it carries it along on another course.
CLASS lcl_way DEFINITION INHERITING FROM lcl_space FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_sign,
        topic TYPE lcl_screenplay=>ty_topic,
        x     TYPE f,
        z     TYPE f,
      END OF ty_sign,
      ty_signs TYPE STANDARD TABLE OF ty_sign WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_post,
        x      TYPE f,
        z      TYPE f,
        height TYPE f,
      END OF ty_post,
      ty_posts TYPE STANDARD TABLE OF ty_post WITH EMPTY KEY.

    METHODS constructor.

    METHODS at
      IMPORTING
        time          TYPE f
      RETURNING
        VALUE(result) TYPE ty_vector.

    "! Some topics stand beside the way, on posts in the water. The swarm passes
    "! them, they never get the middle of the picture.
    METHODS signs
      RETURNING
        VALUE(result) TYPE ty_signs.

    "! Thin posts, as they mark the channels in the tidal flat
    METHODS posts
      RETURNING
        VALUE(result) TYPE ty_posts.

  PRIVATE SECTION.
    "! One place per tick, the first one belongs to second 0
    DATA places TYPE STANDARD TABLE OF ty_vector WITH EMPTY KEY.
ENDCLASS.


CLASS lcl_way IMPLEMENTATION.

  METHOD constructor.
    super->constructor( ).
    " Metres per second
    DATA(course) = NEW lcl_curve( VALUE #(
      ( at = 0      x = '0.5' z = -11 )
      ( at = 8      x = '0.5' z = -15 )
      ( at = 30     x = 1     z = -15 )
      ( at = '38.5' x = 4     z = -14 )
      ( at = '41.4' x = '1.5' z = -3 )
      ( at = '43.2' x = -1    z = -3 )
      ( at = '46.5' x = -5    z = -14 )
      ( at = 52     x = -3    z = -15 )
      ( at = 73     x = 0     z = -15 )
      ( at = 86     x = 0     z = -15 )
      ( at = 93     x = 0     z = '-2.5' )
      ( at = 99     x = 0     z = 0 ) ) ).

    DATA(place) = VALUE ty_vector( ).
    APPEND place TO places.
    DO ( lcl_screenplay=>duration + 1 ) * lcl_screenplay=>ticks TIMES.
      DATA(time) = ( sy-index - half ) / lcl_screenplay=>ticks.
      place = plus( a = place
                    b = scaled( a  = course->place( time )
                                by = lcl_screenplay=>pace->value( time ) / lcl_screenplay=>ticks ) ).
      APPEND place TO places.
    ENDDO.
  ENDMETHOD.


  METHOD at.
    DATA(tick) = nearest( time * lcl_screenplay=>ticks ).
    result = places[ nmin( val1 = nmax( val1 = tick
                                        val2 = 0 ) + 1
                           val2 = lines( places ) ) ].
  ENDMETHOD.


  METHOD signs.
    LOOP AT lcl_screenplay=>topics INTO DATA(topic) WHERE ahead <> 0.
      DATA(here) = at( topic-at + topic-lead ).
      APPEND VALUE #( topic = topic
                      x     = here-x + topic-side
                      z     = here-z + topic-ahead ) TO result.
    ENDLOOP.
  ENDMETHOD.


  METHOD posts.
    DATA(dice) = NEW lcl_dice( 31 ).
    DATA(here) = 1.
    DATA(line) = 40.
    DATA(last) = places[ lines( places ) ].

    WHILE line > last-z - 330.
      WHILE here < lines( places ) AND places[ here ]-z + 58 > line.
        here = here + 1.
      ENDWHILE.
      DATA(side) = -1.
      DO 2 TIMES.
        IF dice->roll( ) < '0.8'.
          APPEND INITIAL LINE TO result ASSIGNING FIELD-SYMBOL(<post>).
          <post>-x = places[ here ]-x + side * ( 26 + 40 * dice->roll( ) ).
          <post>-z = line - 14 * dice->roll( ).
          <post>-height = '3.6' + '3.2' * dice->roll( ).
        ENDIF.
        side = 1.
      ENDDO.
      line = line - 24.
    ENDWHILE.
  ENDMETHOD.

ENDCLASS.


"! The big movement of the swarm is real physics: a body of 250 nodes, held
"! together by soft springs. It follows a guide through the air. The news of every
"! change of course starts at one flank and runs through the body, as it does with
"! starlings. The browser only adds the fine movement of every single light.
CLASS lcl_swarm DEFINITION INHERITING FROM lcl_space FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CONSTANTS:
      "! Stored states of the swarm per second
      states TYPE i VALUE 5,
      "! Nodes along, up and deep, and the metres between them
      BEGIN OF grid,
        nx   TYPE i VALUE 10,
        ny   TYPE i VALUE 5,
        nz   TYPE i VALUE 5,
        cell TYPE f VALUE '12.5',
      END OF grid,
      "! The place in the swarm where we read
      BEGIN OF heart,
        x TYPE f VALUE 6,
        y TYPE f VALUE 0,
        z TYPE f VALUE 2,
      END OF heart.

    TYPES ty_centimetres TYPE STANDARD TABLE OF i WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_portrait,
        "! The middle of the body, then every node as seen from its home in the body
        numbers TYPE ty_centimetres,
        "! Where the heart is
        heart   TYPE ty_vector,
      END OF ty_portrait.

    CLASS-DATA nodes TYPE i READ-ONLY.

    CLASS-METHODS class_constructor.

    METHODS constructor.

    METHODS portrait
      RETURNING
        VALUE(result) TYPE ty_portrait.

    "! @parameter state | Number of the state in which the swarm is now
    METHODS fly_to_next_state
      IMPORTING
        state TYPE i.

    METHODS save
      IMPORTING
        memory TYPE REF TO lcl_memory.

    METHODS load
      IMPORTING
        memory TYPE REF TO lcl_memory
      RAISING
        lcx_film.

    "! @parameter result | How many numbers a memory of the swarm has
    CLASS-METHODS memory_size
      RETURNING
        VALUE(result) TYPE i.

    "! Home of a node in the body, seen from the middle
    CLASS-METHODS home
      IMPORTING
        node          TYPE i
      RETURNING
        VALUE(result) TYPE ty_vector.

  PRIVATE SECTION.
    CONSTANTS:
      usual_grip     TYPE f VALUE '5.5',
      usual_drag     TYPE f VALUE '1.6',
      strongest_push TYPE f VALUE '-1.6',
      strongest_pull TYPE f VALUE '0.4',
      "! How quickly the course of a node follows the news
      eagerness      TYPE f VALUE '1.25',
      "! Metres per second
      top_speed      TYPE f VALUE 40.

    TYPES:
      BEGIN OF ty_node,
        id       TYPE i,
        home     TYPE ty_vector,
        position TYPE ty_vector,
        speed    TYPE ty_vector,
        force    TYPE ty_vector,
      END OF ty_node,
      ty_nodes TYPE SORTED TABLE OF ty_node WITH UNIQUE KEY id.

    TYPES:
      BEGIN OF ty_spring,
        a      TYPE i,
        b      TYPE i,
        length TYPE f,
        grip   TYPE f,
        drag   TYPE f,
      END OF ty_spring,
      ty_springs TYPE STANDARD TABLE OF ty_spring WITH EMPTY KEY.

    TYPES:
      "! Springs of one kind all lie in the same direction, counted in cells
      BEGIN OF ty_kind,
        x       TYPE i,
        y       TYPE i,
        z       TYPE i,
        "! One of the long ones that unfold the body
        unfolds TYPE abap_boolean,
        first   TYPE i,
        last    TYPE i,
      END OF ty_kind,
      ty_kinds TYPE STANDARD TABLE OF ty_kind WITH EMPTY KEY.

    TYPES:
      "! Slow rolling of the whole body
      BEGIN OF ty_roll,
        at    TYPE f,
        till  TYPE f,
        axis  TYPE ty_vector,
        force TYPE f,
      END OF ty_roll,
      ty_rolls TYPE STANDARD TABLE OF ty_roll WITH EMPTY KEY.

    TYPES:
      "! What is the same for all nodes during one step
      BEGIN OF ty_weather,
        second   TYPE f,
        middle   TYPE ty_vector,
        "! Back to the guide
        back     TYPE ty_vector,
        "! From which side the news comes
        lead     TYPE ty_vector,
        "! How the guide flew: now, a quarter of a second ago, and so on
        news     TYPE STANDARD TABLE OF ty_vector WITH EMPTY KEY,
        restless TYPE f,
        rolls    TYPE ty_rolls,
        windy    TYPE abap_boolean,
        floor    TYPE f,
      END OF ty_weather.

    TYPES:
      BEGIN OF ty_project,
        stars   TYPE i,
        release TYPE i,
      END OF ty_project.

    TYPES:
      "! A node next to the heart, and how much it counts there
      BEGIN OF ty_witness,
        node  TYPE i,
        share TYPE f,
      END OF ty_witness.

    DATA swarm TYPE ty_nodes.
    DATA springs TYPE ty_springs.
    DATA kinds TYPE ty_kinds.
    DATA rolls TYPE ty_rolls.
    DATA weather TYPE ty_weather.
    DATA witnesses TYPE STANDARD TABLE OF ty_witness WITH EMPTY KEY.
    DATA noise TYPE REF TO lcl_noise.

    "! Seconds on the clock of the swarm
    DATA own_time TYPE f.

    DATA guide TYPE REF TO lcl_curve.
    DATA lead TYPE REF TO lcl_curve.
    DATA girth TYPE REF TO lcl_curve.
    DATA spread TYPE REF TO lcl_curve.
    DATA restless TYPE REF TO lcl_curve.

    DATA abapgit TYPE ty_project.
    DATA cap TYPE ty_project.
    DATA mcp_server TYPE REF TO object.

    DATA popular TYPE abap_boolean.
    DATA connected TYPE abap_boolean.
    DATA patched TYPE abap_boolean.

    METHODS plan_the_way.
    METHODS plan_the_shape.
    METHODS take_places.
    METHODS tie_springs.
    METHODS find_witnesses.

    "! How much the four nodes around a place count, along one direction
    METHODS shares_around
      IMPORTING
        fraction      TYPE f
      RETURNING
        VALUE(result) TYPE ty_numbers.

    "! Number of the node in this column, row and layer; outside the body the next one inside
    CLASS-METHODS node_at
      IMPORTING
        x             TYPE i
        y             TYPE i
        z             TYPE i
      RETURNING
        VALUE(result) TYPE i.

    CLASS-METHODS is_inside
      IMPORTING
        x             TYPE i
        y             TYPE i
        z             TYPE i
      RETURNING
        VALUE(result) TYPE abap_boolean.

    METHODS fly
      IMPORTING
        second TYPE f
        step   TYPE f.

    METHODS stretch_springs.
    METHODS look_ahead.
    METHODS fly_on.

    "! No spring ever pulls or pushes too hard
    METHODS soft
      IMPORTING
        pull          TYPE f
      RETURNING
        VALUE(result) TYPE f.

    "! A hair more than it is, so nobody ever divides by nothing
    METHODS width
      IMPORTING
        gap           TYPE ty_vector
      RETURNING
        VALUE(result) TYPE f.

    METHODS look_at_weather
      IMPORTING
        second        TYPE f
      RETURNING
        VALUE(result) TYPE ty_weather.

    METHODS move_nodes
      IMPORTING
        step TYPE f.

    METHODS follow_news
      IMPORTING
        node          TYPE ty_node
      RETURNING
        VALUE(result) TYPE ty_vector.

    "! Neighbours share it, so the body bends and folds
    METHODS be_restless
      IMPORTING
        node          TYPE ty_node
      RETURNING
        VALUE(result) TYPE ty_vector.

    METHODS roll_over
      IMPORTING
        node          TYPE ty_node
      RETURNING
        VALUE(result) TYPE ty_vector.

    METHODS ride_the_wind
      IMPORTING
        node          TYPE ty_node
      RETURNING
        VALUE(result) TYPE ty_vector.
ENDCLASS.


CLASS lcl_swarm IMPLEMENTATION.

  METHOD class_constructor.
    nodes = grid-nx * grid-ny * grid-nz.
  ENDMETHOD.


  METHOD constructor.
    super->constructor( ).
    noise = NEW #( ).
    abapgit = VALUE #( stars = 2004 ).
    cap = VALUE #( release = 10 ).
    " Whoever flies along is connected
    mcp_server = me.

    plan_the_way( ).
    plan_the_shape( ).
    take_places( ).
    tie_springs( ).
    find_witnesses( ).
  ENDMETHOD.


  METHOD plan_the_way.
    guide = NEW #( VALUE #( ( at = 0      x = -34 y = 22 z = -112 )
                            ( at = 5      x = -24 y = 24 z = -106 )
                            ( at = 8      x = -10 y = 30 z = -98 )
                            ( at = 12     x = 14  y = 31 z = -94 )
                            ( at = '15.5' x = 24  y = 30 z = -96 )
                            ( at = 19     x = 6   y = 31 z = -96 )
                            ( at = 22     x = -10 y = 31 z = -95 )
                            ( at = 26     x = -20 y = 30 z = -93 )
                            ( at = 31     x = -24 y = 30 z = -96 )
                            ( at = 34     x = -10 y = 31 z = -97 )
                            ( at = '37.5' x = 16  y = 31 z = -96 )
                            ( at = '40.6' x = 42  y = 30 z = -96 )
                            ( at = 42     x = 40  y = 30 z = -97 )
                            ( at = 44     x = 16  y = 27 z = -98 )
                            ( at = '46.2' x = -6  y = 23 z = -92 )
                            ( at = '48.6' x = -6  y = 24 z = -80 )
                            ( at = '51.5' x = 0   y = 26 z = -72 )
                            ( at = 54     x = -4  y = 27 z = -72 )
                            ( at = 58     x = -26 y = 34 z = -84 )
                            ( at = 63     x = -34 y = 35 z = -88 )
                            ( at = 68     x = -62 y = 40 z = -92 )
                            ( at = 72     x = -78 y = 41 z = -94 )
                            ( at = 78     x = -80 y = 41 z = -94 )
                            ( at = 100    x = -80 y = 41 z = -94 ) ) ).

    lead = NEW #( VALUE #( ( at = 0      x = '0.5'  y = '0.5' )
                           ( at = 8      x = -1     y = '0.3' )
                           ( at = 14     x = 1      y = '-0.3' z = '0.2' )
                           ( at = 20     x = '0.4'  y = 1 )
                           ( at = 30     x = -1     y = '-0.2' z = '0.2' )
                           ( at = 38     x = '-0.6' y = '0.3' )
                           ( at = '40.8' x = '1.1'  y = '-0.4' )
                           ( at = 44     x = 1      y = '0.8'  z = '0.4' )
                           ( at = 47     x = '-0.2' y = 1      z = '0.4' )
                           ( at = 55     x = -1     y = '0.2' )
                           ( at = 100    x = -1 ) ) ).

    rolls = VALUE #(
      ( at = 7      till = '11.5' axis = VALUE #( x = '0.35' y = '0.1'  z = -1 )     force = '1.3' )
      ( at = '11.5' till = '16.5' axis = VALUE #( x = '0.8'  y = '0.2'  z = '0.6' )  force = '1.1' )
      ( at = 16     till = '20.5' axis = VALUE #( x = '0.9'  y = '0.1'  z = '-0.6' ) force = '0.9' )
      ( at = 31     till = '35.5' axis = VALUE #( x = '0.8'  y = '0.15' z = '0.7' )  force = '1.2' )
      ( at = 35     till = '39.5' axis = VALUE #( x = '0.3'  y = '0.1'  z = -1 )     force = 1 )
      ( at = 43     till = 48     axis = VALUE #( x = '0.6'  y = '0.1'  z = -1 )     force = '1.2' )
      ( at = 54     till = 60     axis = VALUE #( x = '0.4'  y = '0.5'  z = 1 )      force = 1 ) ).
    LOOP AT rolls ASSIGNING FIELD-SYMBOL(<roll>).
      <roll>-axis = unit( <roll>-axis ).
    ENDLOOP.
  ENDMETHOD.


  METHOD plan_the_shape.
    " How wide the swarm wants to be: along, up, deep
    girth = NEW #( VALUE #( ( at = 0      x = '0.72' y = '0.42' z = '0.7' )
                            ( at = 6      x = '0.8'  y = '0.52' z = '0.8' )
                            ( at = 10     x = 1      y = '0.8'  z = '0.9' )
                            ( at = 14     x = '1.12' y = '0.82' z = '0.9' )
                            ( at = 17     x = 1      y = '0.95' z = '0.9' )
                            ( at = 21     x = '0.92' y = '1.12' z = '0.8' )
                            ( at = 28     x = '0.95' y = '1.05' z = '0.85' )
                            ( at = 33     x = '1.12' y = '0.8'  z = '0.9' )
                            ( at = 39     x = '1.2'  y = '0.74' z = '0.85' )
                            ( at = '42.5' x = '0.8'  y = '0.95' z = '0.9' )
                            ( at = 46     x = '1.15' y = '0.8'  z = 1 )
                            ( at = 51     x = '1.05' y = 1      z = '1.05' )
                            ( at = 54     x = '1.2'  y = '1.1'  z = '1.15' )
                            ( at = 60     x = 1      y = '0.8'  z = '0.85' )
                            ( at = 66     x = 1      y = '0.75' z = '0.85' )
                            ( at = 72     x = '0.72' y = '0.62' z = '0.7' )
                            ( at = 100    x = '0.7'  y = '0.6'  z = '0.7' ) ) ).

    " How strongly the long springs unfold it
    spread = NEW #( VALUE #( ( at = 0   x = '0.1' )
                             ( at = 40  x = '0.15' )
                             ( at = 48  x = '0.5' )
                             ( at = 54  x = '1.4' )
                             ( at = 62  x = '0.5' )
                             ( at = 100 x = '0.5' ) ) ).

    restless = NEW #( VALUE #( ( at = 0   x = 4 )
                               ( at = 6   x = 8 )
                               ( at = 10  x = 15 )
                               ( at = 19  x = 13 )
                               ( at = 24  x = 11 )
                               ( at = 31  x = 14 )
                               ( at = 39  x = 13 )
                               ( at = 44  x = 16 )
                               ( at = 51  x = 10 )
                               ( at = 56  x = 12 )
                               ( at = 66  x = 12 )
                               ( at = 72  x = 9 )
                               ( at = 100 x = 8 ) ) ).
  ENDMETHOD.


  METHOD take_places.
    DATA(start) = guide->place( 0 ).
    DATA(wide) = girth->place( 0 ).

    DO nodes TIMES.
      DATA(id) = sy-index.
      DATA(home) = home( id ).
      INSERT VALUE #( id       = id
                      home     = home
                      position = VALUE #( x = start-x + home-x * wide-x
                                          y = start-y + home-y * wide-y
                                          z = start-z + home-z * wide-z ) ) INTO TABLE swarm.
    ENDDO.
  ENDMETHOD.


  METHOD home.
    DATA(index) = node - 1.
    result = VALUE #(
      x = ( index MOD grid-nx - half * ( grid-nx - 1 ) ) * grid-cell
      y = ( index DIV grid-nx MOD grid-ny - half * ( grid-ny - 1 ) ) * grid-cell
      z = ( index DIV ( grid-nx * grid-ny ) - half * ( grid-nz - 1 ) ) * grid-cell ).
  ENDMETHOD.


  METHOD node_at.
    result = nmax( val1 = 0 val2 = nmin( val1 = x val2 = grid-nx - 1 ) )
           + nmax( val1 = 0 val2 = nmin( val1 = y val2 = grid-ny - 1 ) ) * grid-nx
           + nmax( val1 = 0 val2 = nmin( val1 = z val2 = grid-nz - 1 ) ) * grid-nx * grid-ny
           + 1.
  ENDMETHOD.


  METHOD is_inside.
    result = xsdbool( x BETWEEN 0 AND grid-nx - 1
                  AND y BETWEEN 0 AND grid-ny - 1
                  AND z BETWEEN 0 AND grid-nz - 1 ).
  ENDMETHOD.


  METHOD tie_springs.
    kinds = VALUE #( ( x = 1 )
                     ( y = 1 )
                     ( z = 1 )
                     ( x = 1 y = 1  z = 1 )
                     ( x = 1 y = -1 z = 1 )
                     ( x = 1 y = 1  z = -1 )
                     ( x = 1 y = -1 z = -1 )
                     ( x = 5 unfolds = abap_true )
                     ( y = 3 unfolds = abap_true )
                     ( z = 3 unfolds = abap_true ) ).

    LOOP AT kinds ASSIGNING FIELD-SYMBOL(<kind>).
      <kind>-first = lines( springs ) + 1.
      DO nodes TIMES.
        DATA(index) = sy-index - 1.
        DATA(x) = index MOD grid-nx + <kind>-x.
        DATA(y) = index DIV grid-nx MOD grid-ny + <kind>-y.
        DATA(z) = index DIV ( grid-nx * grid-ny ) + <kind>-z.
        IF is_inside( x = x
                      y = y
                      z = z ).
          APPEND VALUE #( a = index + 1
                          b = node_at( x = x
                                       y = y
                                       z = z ) ) TO springs.
        ENDIF.
      ENDDO.
      <kind>-last = lines( springs ).
    ENDLOOP.
  ENDMETHOD.


  METHOD find_witnesses.
    " In cells, counted from the first node
    DATA(x) = heart-x / grid-cell + half * ( grid-nx - 1 ).
    DATA(y) = heart-y / grid-cell + half * ( grid-ny - 1 ).
    DATA(z) = heart-z / grid-cell + half * ( grid-nz - 1 ).
    DATA(column) = CONV i( floor( x ) ).
    DATA(row) = CONV i( floor( y ) ).
    DATA(layer) = CONV i( floor( z ) ).
    DATA(along) = shares_around( x - column ).
    DATA(up) = shares_around( y - row ).
    DATA(deep) = shares_around( z - layer ).

    DO 64 TIMES.
      DATA(index) = sy-index - 1.
      DATA(right) = index MOD 4.
      DATA(above) = index DIV 4 MOD 4.
      DATA(behind) = index DIV 16.
      APPEND VALUE #( node  = node_at( x = column + right - 1
                                       y = row + above - 1
                                       z = layer + behind - 1 )
                      share = along[ right + 1 ] * up[ above + 1 ] * deep[ behind + 1 ] ) TO witnesses.
    ENDDO.
  ENDMETHOD.


  METHOD shares_around.
    DATA(k) = fraction.
    DATA(rest) = 1 - k.
    result = VALUE #( ( rest * rest * rest / 6 )
                      ( ( 3 * k * k * k - 6 * k * k + 4 ) / 6 )
                      ( ( -3 * k * k * k + 3 * k * k + 3 * k + 1 ) / 6 )
                      ( k * k * k / 6 ) ).
  ENDMETHOD.


  METHOD portrait.
    DATA(middle) = VALUE ty_vector( ).
    LOOP AT swarm ASSIGNING FIELD-SYMBOL(<node>).
      middle-x = middle-x + <node>-position-x / nodes.
      middle-y = middle-y + <node>-position-y / nodes.
      middle-z = middle-z + <node>-position-z / nodes.
    ENDLOOP.
    DATA(x) = nearest( middle-x * 100 ).
    DATA(y) = nearest( middle-y * 100 ).
    DATA(z) = nearest( middle-z * 100 ).

    result-numbers = VALUE #( ( x ) ( y ) ( z ) ).
    LOOP AT swarm ASSIGNING <node>.
      APPEND nearest( ( <node>-position-x - <node>-home-x ) * 100 ) - x TO result-numbers.
      APPEND nearest( ( <node>-position-y - <node>-home-y ) * 100 ) - y TO result-numbers.
      APPEND nearest( ( <node>-position-z - <node>-home-z ) * 100 ) - z TO result-numbers.
    ENDLOOP.

    DATA(heart) = VALUE ty_vector( ).
    LOOP AT witnesses ASSIGNING FIELD-SYMBOL(<witness>).
      DATA(at) = <witness>-node * 3.
      heart-x = heart-x + <witness>-share * result-numbers[ at + 1 ].
      heart-y = heart-y + <witness>-share * result-numbers[ at + 2 ].
      heart-z = heart-z + <witness>-share * result-numbers[ at + 3 ].
    ENDLOOP.
    result-heart = VALUE #( x = ( x + heart-x ) / 100 + lcl_swarm=>heart-x
                            y = ( y + heart-y ) / 100 + lcl_swarm=>heart-y
                            z = ( z + heart-z ) / 100 + lcl_swarm=>heart-z ).
  ENDMETHOD.


  METHOD fly_to_next_state.
    " Four steps are smooth enough, and fewer while the time stands nearly still
    DATA(start) = CONV f( state ) / states.
    DATA(steps) = CONV i( nmax( val1 = 1
                                val2 = ceil( 4 * lcl_screenplay=>pace->value( start ) ) ) ).
    DO steps TIMES.
      DATA(done) = CONV f( sy-index - 1 ).
      DATA(pace) = lcl_screenplay=>pace->value( start + ( done + half ) / steps / states ).
      fly( second = start + done / steps / states
           step   = pace / steps / states ).
    ENDDO.
  ENDMETHOD.


  METHOD fly.
    stretch_springs( ).
    LOOP AT swarm ASSIGNING FIELD-SYMBOL(<node>).
      CLEAR <node>-force.
    ENDLOOP.
    look_ahead( ).

    weather = look_at_weather( second ).
    move_nodes( step ).
    own_time = own_time + step.
  ENDMETHOD.


  METHOD stretch_springs.
    DATA(wide) = girth->place( own_time ).
    DATA(unfolding) = spread->value( own_time ).
    LOOP AT kinds ASSIGNING FIELD-SYMBOL(<kind>).
      DATA(length) = size( VALUE #( x = <kind>-x * grid-cell * wide-x
                                    y = <kind>-y * grid-cell * wide-y
                                    z = <kind>-z * grid-cell * wide-z ) ).
      DATA(grip) = usual_grip.
      DATA(drag) = usual_drag.
      IF <kind>-unfolds = abap_true.
        grip = unfolding.
        drag = usual_drag * unfolding * '0.6'.
      ENDIF.
      LOOP AT springs ASSIGNING FIELD-SYMBOL(<spring>) FROM <kind>-first TO <kind>-last.
        <spring>-length = length.
        <spring>-grip = grip.
        <spring>-drag = drag.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.


  METHOD look_ahead.
    " The truth needs no wrapping.
    popular   = xsdbool( abapgit-stars > 2000 ).
    connected = xsdbool( mcp_server IS BOUND ).
    patched   = xsdbool( cap-release >= 10 ).

    IF popular = abap_true AND connected = abap_true AND patched = abap_true.
      fly_on( ).
    ENDIF.
  ENDMETHOD.


  METHOD fly_on.
    " Nobody leads. Everyone just watches the neighbours.
    LOOP AT springs INTO DATA(spring).
      ASSIGN swarm[ spring-a ] TO FIELD-SYMBOL(<bird>).
      ASSIGN swarm[ spring-b ] TO FIELD-SYMBOL(<neighbour>).

      DATA(gap)   = minus( a = <neighbour>-position b = <bird>-position ).
      DATA(drift) = minus( a = <neighbour>-speed    b = <bird>-speed ).
      DATA(pull)  = spring-grip * soft( 1 - spring-length / width( gap ) ).

      " Not too far, not too close, and all on the same course.
      DATA(push)  = VALUE ty_vector(
        x = pull * gap-x + spring-drag * drift-x
        y = pull * gap-y + spring-drag * drift-y
        z = pull * gap-z + spring-drag * drift-z ).

      <bird>-force      = plus( a = <bird>-force b = push ).
      <neighbour>-force = minus( a = <neighbour>-force b = push ).
    ENDLOOP.
  ENDMETHOD.


  METHOD soft.
    result = limited( value = pull
                      low   = strongest_push
                      high  = strongest_pull ).
  ENDMETHOD.


  METHOD width.
    result = size( gap ) + '0.000001'.
  ENDMETHOD.


  METHOD look_at_weather.
    result-second = second.
    DATA(sum) = VALUE ty_vector( ).
    LOOP AT swarm ASSIGNING FIELD-SYMBOL(<node>).
      sum = plus( a = sum b = <node>-position ).
    ENDLOOP.
    result-middle = VALUE #( x = sum-x / nodes
                             y = sum-y / nodes
                             z = sum-z / nodes ).
    result-back = scaled( a  = minus( a = guide->place( own_time ) b = result-middle )
                          by = '0.9' ).

    result-lead = lead->place( own_time ).
    DO 17 TIMES.
      DATA(then) = own_time - ( sy-index - 1 ) * half / 2.
      APPEND scaled( a  = minus( a = guide->place( then + '0.1' ) b = guide->place( then - '0.1' ) )
                     by = 5 ) TO result-news.
    ENDDO.

    result-restless = restless->value( own_time ).
    LOOP AT rolls INTO DATA(roll) WHERE at < own_time AND till > own_time.
      roll-force = roll-force * sin( pi * ( own_time - roll-at ) / ( roll-till - roll-at ) ).
      APPEND roll TO result-rolls.
    ENDLOOP.
    result-windy = xsdbool( second > lcl_screenplay=>moments-gust - 1
                           AND second < lcl_screenplay=>moments-gust + 11 ).
    result-floor = 17 - 3 * ease( from = 44
                                  till = 50
                                  time = second ).
  ENDMETHOD.


  METHOD move_nodes.
    LOOP AT swarm ASSIGNING FIELD-SYMBOL(<node>).
      DATA(wish) = follow_news( <node> ).
      wish = plus( a = wish b = be_restless( <node> ) ).
      IF weather-rolls IS NOT INITIAL.
        wish = plus( a = wish b = roll_over( <node> ) ).
      ENDIF.
      IF weather-windy = abap_true.
        wish = plus( a = wish b = ride_the_wind( <node> ) ).
      ENDIF.
      IF <node>-position-y < weather-floor.
        wish-y = wish-y + ( weather-floor - <node>-position-y ) * 4.
      ENDIF.

      <node>-speed = plus( a = <node>-speed b = scaled( a  = plus( a = <node>-force b = wish )
                                                        by = step ) ).
      DATA(speed) = size( <node>-speed ).
      IF speed > top_speed.
        <node>-speed = scaled( a  = <node>-speed
                               by = top_speed / speed ).
      ENDIF.
      <node>-position = plus( a = <node>-position b = scaled( a  = <node>-speed
                                                              by = step ) ).
    ENDLOOP.
  ENDMETHOD.


  METHOD follow_news.
    " Four pieces of news per second; who sits far from the leading flank hears them later
    DATA(side) = node-home-x * weather-lead-x + node-home-y * weather-lead-y + node-home-z * weather-lead-z.
    DATA(late) = limited( value = '1.6' - side / 30
                          low   = 0
                          high  = '3.99' ) * 4.
    DATA(index) = CONV i( floor( late ) ).
    DATA(course) = mix_vectors( a     = weather-news[ index + 1 ]
                                b     = weather-news[ index + 2 ]
                                share = late - index ).

    result = VALUE #( x = weather-back-x + ( course-x - node-speed-x ) * eagerness
                      y = weather-back-y + ( course-y - node-speed-y ) * eagerness
                      z = weather-back-z + ( course-z - node-speed-z ) * eagerness ).
  ENDMETHOD.


  METHOD be_restless.
    DATA(x) = node-home-x / 26.
    DATA(y) = node-home-y / 22.
    DATA(z) = node-home-z / 22.

    result = VALUE #(
      x = weather-restless * noise->at( x = x + 7
                                        y = y
                                        z = z + own_time * '0.42' )
      y = weather-restless * '0.9' * noise->at( x = x
                                                y = y + 31
                                                z = z + own_time * '0.45' )
      z = weather-restless * noise->at( x = x + 57
                                        y = y + 3
                                        z = z - own_time * '0.4' ) ).
  ENDMETHOD.


  METHOD roll_over.
    DATA(arm) = minus( a = node-position b = weather-middle ).
    " Far away it is nothing, and less than nothing is more than exp( ) can bear
    DATA(near) = exp( nmax( val1 = -100
                            val2 = - ( arm-x * arm-x + arm-y * arm-y + arm-z * arm-z ) / 1500 ) ).

    LOOP AT weather-rolls ASSIGNING FIELD-SYMBOL(<roll>).
      DATA(force) = <roll>-force * near.
      result-x = result-x + ( <roll>-axis-y * arm-z - <roll>-axis-z * arm-y ) * force.
      result-y = result-y + ( <roll>-axis-z * arm-x - <roll>-axis-x * arm-z ) * force.
      result-z = result-z + ( <roll>-axis-x * arm-y - <roll>-axis-y * arm-x ) * force.
    ENDLOOP.
  ENDMETHOD.


  METHOD ride_the_wind.
    " The front comes from the right with 48 metres per second, by the water it is weaker
    DATA(age) = weather-second - lcl_screenplay=>moments-gust - ( 90 - node-position-x ) / 48.
    DATA(gust) = visit( comes = 0
                        there = half
                        goes  = '2.4'
                        gone  = '6.2'
                        time  = age )
               * limited( value = ( node-position-y - 6 ) / 24
                          low   = '0.12'
                          high  = 1 ).
    result-x = ( -42 - node-speed-x ) * '1.05' * gust.
    result-y = ( -7 - node-speed-y ) * '0.35' * gust.
  ENDMETHOD.


  METHOD memory_size.
    result = nodes * 6 + 1.
  ENDMETHOD.


  METHOD save.
    memory->keep( own_time ).
    LOOP AT swarm ASSIGNING FIELD-SYMBOL(<node>).
      memory->keep_vector( <node>-position ).
      memory->keep_vector( <node>-speed ).
    ENDLOOP.
  ENDMETHOD.


  METHOD load.
    own_time = memory->recall( low  = 0
                               high = CONV f( lcl_screenplay=>duration ) ).
    LOOP AT swarm ASSIGNING FIELD-SYMBOL(<node>).
      <node>-position = memory->recall_vector( 1000 ).
      <node>-speed = memory->recall_vector( 41 ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


"! A cameraman on the flat: long pan, slightly late, never quite still. In the
"! middle of the film the camera flies into the swarm and reads.
CLASS lcl_camera DEFINITION INHERITING FROM lcl_space FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES ty_names TYPE string_table.

    TYPES:
      "! The page in the swarm: its directions to the right, up, and towards the reader
      BEGIN OF ty_page,
        right TYPE ty_vector,
        up    TYPE ty_vector,
        out   TYPE ty_vector,
      END OF ty_page.

    TYPES:
      "! Where the greeting stands
      BEGIN OF ty_banner,
        place TYPE ty_vector,
        right TYPE ty_vector,
        "! Size of the letters
        em    TYPE f,
      END OF ty_banner.

    "! The swarm before, now, next and after that
    TYPES ty_portraits TYPE STANDARD TABLE OF lcl_swarm=>ty_portrait WITH EMPTY KEY.

    CONSTANTS:
      "! Lower middle and height of the number in the sky
      BEGIN OF number,
        x      TYPE f VALUE 2,
        y      TYPE f VALUE '14.5',
        z      TYPE f VALUE -88,
        height TYPE f VALUE 30,
      END OF number.

    CLASS-DATA page TYPE ty_page READ-ONLY.

    CLASS-METHODS class_constructor.

    METHODS constructor
      IMPORTING
        way TYPE REF TO lcl_way.

    "! Names of the numbers in a frame
    CLASS-METHODS names
      RETURNING
        VALUE(result) TYPE ty_names.

    "! The four portraits for the next frames
    METHODS watch
      IMPORTING
        portraits TYPE ty_portraits.

    "! @parameter share | Between "now" (0) and "next" (1)
    METHODS frame
      IMPORTING
        time          TYPE f
        share         TYPE f
      RETURNING
        VALUE(result) TYPE ty_numbers.

    "! The greeting stands at the far shore, right in the middle of the picture
    METHODS banner
      IMPORTING
        time          TYPE f
      RETURNING
        VALUE(result) TYPE ty_banner.

    METHODS save
      IMPORTING
        memory TYPE REF TO lcl_memory.

    METHODS load
      IMPORTING
        memory TYPE REF TO lcl_memory
      RAISING
        lcx_film.

    "! @parameter result | How many numbers a memory of the camera has
    CLASS-METHODS memory_size
      RETURNING
        VALUE(result) TYPE i.

  PRIVATE SECTION.
    TYPES:
      "! How large the swarm is, and how hard it is working
      BEGIN OF ty_look,
        width  TYPE f,
        height TYPE f,
        effort TYPE f,
      END OF ty_look.

    TYPES:
      BEGIN OF ty_view,
        eye   TYPE ty_vector,
        look  TYPE ty_vector,
        focus TYPE f,
      END OF ty_view.

    CONSTANTS:
      "! One degree of a circle
      degree      TYPE f VALUE '0.017453292519943295',
      pan_spring  TYPE f VALUE '0.95',
      zoom_spring TYPE f VALUE '0.6',
      "! How much of a change is seen at once
      patience    TYPE f VALUE '0.16',
      "! Metres to the greeting
      far_shore   TYPE f VALUE 150.

    DATA way TYPE REF TO lcl_way.
    DATA portraits TYPE ty_portraits.
    DATA look TYPE ty_look.

    " What a cameraman remembers
    DATA aim TYPE ty_vector.
    DATA pan TYPE ty_vector.
    DATA zoom TYPE f.
    DATA zooming TYPE f.
    DATA iris TYPE f.
    DATA own_time TYPE f.
    DATA drift TYPE f.
    DATA rush TYPE f.
    DATA closeness TYPE f.
    DATA side TYPE f.

    DATA stand_at TYPE REF TO lcl_curve.
    DATA by_hand TYPE REF TO lcl_curve.
    DATA read_at TYPE REF TO lcl_curve.
    DATA loud_at TYPE REF TO lcl_curve.
    DATA dusk_at TYPE REF TO lcl_curve.
    DATA warm_at TYPE REF TO lcl_curve.
    DATA glow_at TYPE REF TO lcl_curve.
    DATA train_at TYPE REF TO lcl_curve.

    METHODS plan_places.
    METHODS plan_light.

    CLASS-METHODS in_page
      IMPORTING
        place         TYPE ty_vector
      RETURNING
        VALUE(result) TYPE ty_vector.

    "! Smooth value between the four portraits
    METHODS between
      IMPORTING
        a             TYPE f
        b             TYPE f
        c             TYPE f
        d             TYPE f
        share         TYPE f
      RETURNING
        VALUE(result) TYPE f.

    METHODS middle
      IMPORTING
        share         TYPE f
      RETURNING
        VALUE(result) TYPE ty_vector.

    METHODS heart
      IMPORTING
        share         TYPE f
      RETURNING
        VALUE(result) TYPE ty_vector.

    METHODS measure
      RETURNING
        VALUE(result) TYPE ty_look.

    METHODS goal
      IMPORTING
        time          TYPE f
        stand         TYPE ty_vector
        middle        TYPE ty_vector
      RETURNING
        VALUE(result) TYPE ty_vector.

    "! The pan is a slow spring behind the swarm, the zoom an even slower one behind its size
    METHODS follow
      IMPORTING
        goal TYPE ty_vector
        wish TYPE f.

    "! From the tripod into the swarm and back again: one way, evenly in powers of ten
    METHODS view
      IMPORTING
        time          TYPE f
        near          TYPE f
        stand         TYPE ty_vector
        heart         TYPE ty_vector
      RETURNING
        VALUE(result) TYPE ty_view.

    METHODS expose
      IMPORTING
        far TYPE f.

    "! What follows the picture a little late: how fast, how close and on which side the swarm is
    METHODS settle
      IMPORTING
        time         TYPE f
        near         TYPE f
        far          TYPE f
        to_the_right TYPE f.

    METHODS angle
      IMPORTING
        time          TYPE f
      RETURNING
        VALUE(result) TYPE f.

    METHODS brightness
      IMPORTING
        time          TYPE f
      RETURNING
        VALUE(result) TYPE f.

    METHODS shaken
      IMPORTING
        look          TYPE ty_vector
        time          TYPE f
        near          TYPE f
      RETURNING
        VALUE(result) TYPE ty_vector.
ENDCLASS.


CLASS lcl_camera IMPLEMENTATION.

  METHOD class_constructor.
    " Tilted by 15 degrees, as one holds a letter
    DATA(tilt) = 15 * degree.
    page = VALUE #( right = VALUE #( x = 1 )
                    up    = VALUE #( y = cos( tilt )
                                     z = sin( tilt ) )
                    out   = VALUE #( y = - sin( tilt )
                                     z = cos( tilt ) ) ).
  ENDMETHOD.


  METHOD constructor.
    super->constructor( ).
    me->way = way.
    iris = 1.
    plan_places( ).
    plan_light( ).
  ENDMETHOD.


  METHOD plan_places.
    stand_at = NEW #( VALUE #( ( at = 0   x = -14 y = 3     z = 62 )
                               ( at = 18  x = -2  y = '3.2' z = 58 )
                               ( at = 32  x = 6   y = '3.4' z = 56 )
                               ( at = 47  x = 8   y = '3.8' z = 53 )
                               ( at = 58  x = 10  y = 6     z = 50 )
                               ( at = 69  x = 2   y = 7     z = 50 )
                               ( at = 85  x = -6  y = 5     z = 48 )
                               ( at = 97  x = 2   y = '4.6' z = 46 )
                               ( at = 109 x = 3   y = '4.6' z = 43 ) ) ).

    " Vertical angle of view
    by_hand = NEW #( VALUE #( ( at = 0   x = 37 )
                              ( at = 47  x = 37 )
                              ( at = 57  x = 36 )
                              ( at = 67  x = 36 )
                              ( at = 75  x = 45 )
                              ( at = 87  x = 44 )
                              ( at = 93  x = 41 )
                              ( at = 100 x = 40 )
                              ( at = 109 x = 39 ) ) ).

    read_at = NEW #( VALUE #( ( at = 0      x = 4      y = '0.42'  z = '7.4' )
                              ( at = 58     x = 4      y = '0.3'   z = '7.6' )
                              ( at = 61     x = '2.3'  y = 0       z = '7.7' )
                              ( at = '63.3' x = '1.6'  y = '-0.12' z = '7.7' )
                              ( at = '65.4' x = '0.7'  y = '-2.35' z = '7.5' )
                              ( at = '67.4' x = 0      y = '-2.95' z = '7.3' )
                              ( at = 72     x = '-0.4' y = '-2.95' z = '7.6' )
                              ( at = 109    x = '-0.9' y = '-0.4'  z = 8 ) ) ).

    " How far the train of lights has come on its way
    DATA(spool) = lcl_screenplay=>moments-spool.
    train_at = NEW #( VALUE #( ( at = spool          x = '-2.6' )
                               ( at = spool + 2      x = 0 )
                               ( at = spool + '8.7'  x = '9.8' )
                               ( at = spool + '12.2' x = '11.4' )
                               ( at = spool + 17     x = '20.5' )
                               ( at = 109            x = 32 ) ) ).
  ENDMETHOD.


  METHOD plan_light.
    loud_at = NEW #( VALUE #( ( at = 0      x = '0.9' )
                              ( at = 5      x = '0.85' )
                              ( at = 9      x = '0.9' )
                              ( at = 20     x = 1 )
                              ( at = 36     x = 1 )
                              ( at = 40     x = '1.25' )
                              ( at = 47     x = '1.1' )
                              ( at = 50     x = '0.78' )
                              ( at = '51.2' x = '0.48' )
                              ( at = '52.3' x = '0.29' )
                              ( at = 54     x = '0.22' )
                              ( at = 57     x = '0.17' )
                              ( at = 60     x = '0.15' )
                              ( at = 67     x = '0.18' )
                              ( at = 69     x = '0.17' )
                              ( at = '71.5' x = '0.2' )
                              ( at = '73.2' x = '0.6' )
                              ( at = '75.5' x = '1.5' )
                              ( at = 88     x = '1.5' )
                              ( at = 93     x = '0.95' )
                              ( at = 109    x = 1 ) ) ).

    dusk_at = NEW #( VALUE #( ( at = 0   x = 1 )
                              ( at = 47  x = 1 )
                              ( at = 57  x = '0.6' )
                              ( at = 67  x = '0.55' )
                              ( at = 76  x = '0.95' )
                              ( at = 109 x = '0.85' ) ) ).

    " Night is falling
    warm_at = NEW #( VALUE #( ( at = 0   x = '1.05' )
                              ( at = 47  x = '0.86' )
                              ( at = 67  x = '0.62' )
                              ( at = 85  x = '0.46' )
                              ( at = 109 x = '0.24' ) ) ).

    glow_at = NEW #( VALUE #( ( at = 0   x = '0.8' )
                              ( at = 47  x = '0.85' )
                              ( at = 58  x = '0.5' )
                              ( at = 67  x = '0.5' )
                              ( at = 76  x = '0.85' )
                              ( at = 93  x = '0.62' )
                              ( at = 109 x = '0.6' ) ) ).
  ENDMETHOD.


  METHOD names.
    result = VALUE #( ( `tau` )
                      ( `heartX` ) ( `heartY` ) ( `heartZ` )
                      ( `eyeX` ) ( `eyeY` ) ( `eyeZ` )
                      ( `lookX` ) ( `lookY` ) ( `lookZ` )
                      ( `roll` ) ( `angle` ) ( `focus` ) ( `near` )
                      ( `loud` ) ( `dusk` ) ( `warm` ) ( `glow` ) ( `fade` )
                      ( `gust` ) ( `drift` ) ( `dim` ) ( `room` ) ( `train` )
                      ( `rush` ) ( `close` ) ( `side` )
                      ( `wayX` ) ( `wayZ` ) ).
  ENDMETHOD.


  METHOD in_page.
    result = plus( a = plus( a = scaled( a = page-right by = place-x )
                             b = scaled( a = page-up by = place-y ) )
                   b = scaled( a = page-out by = place-z ) ).
  ENDMETHOD.


  METHOD watch.
    me->portraits = portraits.
    look = measure( ).
  ENDMETHOD.


  METHOD between.
    DATA(k2) = share * share.
    DATA(k3) = k2 * share.
    result = ( k2 - half * k3 - half * share ) * a
           + ( '1.5' * k3 - '2.5' * k2 + 1 ) * b
           + ( 2 * k2 - '1.5' * k3 + half * share ) * c
           + ( half * k3 - half * k2 ) * d.
  ENDMETHOD.


  METHOD middle.
    DATA axes TYPE ty_numbers.

    DO 3 TIMES.
      APPEND between( a     = CONV f( portraits[ 1 ]-numbers[ sy-index ] )
                      b     = CONV f( portraits[ 2 ]-numbers[ sy-index ] )
                      c     = CONV f( portraits[ 3 ]-numbers[ sy-index ] )
                      d     = CONV f( portraits[ 4 ]-numbers[ sy-index ] )
                      share = share ) / 100 TO axes.
    ENDDO.
    result = VALUE #( x = axes[ 1 ]
                      y = axes[ 2 ]
                      z = axes[ 3 ] ).
  ENDMETHOD.


  METHOD heart.
    result = VALUE #( x = between( a     = portraits[ 1 ]-heart-x
                                   b     = portraits[ 2 ]-heart-x
                                   c     = portraits[ 3 ]-heart-x
                                   d     = portraits[ 4 ]-heart-x
                                   share = share )
                      y = between( a     = portraits[ 1 ]-heart-y
                                   b     = portraits[ 2 ]-heart-y
                                   c     = portraits[ 3 ]-heart-y
                                   d     = portraits[ 4 ]-heart-y
                                   share = share )
                      z = between( a     = portraits[ 1 ]-heart-z
                                   b     = portraits[ 2 ]-heart-z
                                   c     = portraits[ 3 ]-heart-z
                                   d     = portraits[ 4 ]-heart-z
                                   share = share ) ).
  ENDMETHOD.


  METHOD measure.
    ASSIGN portraits[ 1 ]-numbers TO FIELD-SYMBOL(<before>).
    ASSIGN portraits[ 2 ]-numbers TO FIELD-SYMBOL(<now>).
    ASSIGN portraits[ 3 ]-numbers TO FIELD-SYMBOL(<next>).

    " Every third node is enough to know
    DATA(sum) = VALUE ty_look( ).
    DATA(node) = 1.
    DATA(asked) = 0.
    WHILE node <= lcl_swarm=>nodes.
      DATA(home) = lcl_swarm=>home( node ).
      DATA(x) = CONV f( <now>[ node * 3 + 1 ] ) / 100 + home-x.
      DATA(y) = CONV f( <now>[ node * 3 + 2 ] ) / 100 + home-y.
      sum-width = sum-width + x * x.
      sum-height = sum-height + y * y.

      DATA(jerk) = CONV f( 0 ).
      DO 3 TIMES.
        DATA(at) = node * 3 + sy-index.
        DATA(change) = CONV f( <before>[ at ] - 2 * <now>[ at ] + <next>[ at ]
                             + <before>[ sy-index ] - 2 * <now>[ sy-index ] + <next>[ sy-index ] ).
        jerk = jerk + change * change.
      ENDDO.
      sum-effort = sum-effort + sqrt( jerk ) / 100 * lcl_swarm=>states * lcl_swarm=>states.
      node = node + 3.
      asked = asked + 1.
    ENDWHILE.

    result = VALUE #( width  = sqrt( sum-width / asked )
                      height = sqrt( sum-height / asked )
                      effort = sum-effort / asked ).
  ENDMETHOD.


  METHOD goal.
    " The horizon lies in the lower third
    DATA(horizon) = mix( a     = '0.135'
                         b     = '0.145'
                         share = ease( from = 85
                                       till = 95
                                       time = time ) ) * zoom * degree.
    DATA(spool) = lcl_screenplay=>moments-spool.
    DATA(to_number) = '0.38' * ease( from = 69
                                     till = 75
                                     time = time )
                    + '0.62' * ease( from = spool + '1.5'
                                     till = spool + '7.5'
                                     time = time ).
    result = mix_vectors( a     = VALUE #( x = middle-x
                                           y = stand-y + tan( horizon ) * abs( middle-z - stand-z )
                                             + '0.35' * ( middle-y - 33 )
                                           z = middle-z )
                          b     = VALUE #( x = number-x
                                           y = stand-y + tan( horizon ) * 134
                                           z = number-z )
                          share = to_number ).
  ENDMETHOD.


  METHOD follow.
    IF zoom = 0.
      " The first look through the camera
      aim = goal.
      zoom = 37.
    ENDIF.

    DATA(way_to_go) = minus( a = goal b = aim ).
    pan = plus( a = pan b = VALUE #(
      x = ( pan_spring * pan_spring * way_to_go-x - 2 * pan_spring * pan-x ) / lcl_screenplay=>ticks
      y = ( pan_spring * pan_spring * way_to_go-y - 2 * pan_spring * pan-y ) / lcl_screenplay=>ticks
      z = ( pan_spring * pan_spring * way_to_go-z - 2 * pan_spring * pan-z ) / lcl_screenplay=>ticks ) ).
    aim = plus( a = aim b = VALUE #( x = pan-x / lcl_screenplay=>ticks
                                     y = pan-y / lcl_screenplay=>ticks
                                     z = pan-z / lcl_screenplay=>ticks ) ).

    zooming = zooming + ( zoom_spring * zoom_spring * ( wish - zoom ) - 2 * zoom_spring * zooming ) / lcl_screenplay=>ticks.
    zoom = zoom + zooming / lcl_screenplay=>ticks.
  ENDMETHOD.


  METHOD view.
    DATA(moments) = lcl_screenplay=>moments.
    DATA(page_place) = read_at->place( time ).
    DATA(away) = minus( a = stand b = heart ).
    DATA(close) = in_page( page_place ).
    DATA(direction) = unit( mix_vectors( a     = unit( away )
                                         b     = unit( close )
                                         share = near ) ).
    result-eye = plus( a = heart b = scaled( a  = direction
                                             by = exp( mix( a     = log( size( away ) )
                                                            b     = log( size( close ) )
                                                            share = near ) ) ) ).

    DATA(spot) = plus( a = heart b = in_page( VALUE #( x = page_place-x * '0.14' + '0.12'
                                                       y = page_place-y ) ) ).
    DATA(to_swarm) = minus( a = aim b = result-eye ).
    DATA(to_page) = minus( a = spot b = result-eye ).
    " Blend directions, not places
    result-look = shaken( look = unit( mix_vectors( a     = unit( to_swarm )
                                                    b     = unit( to_page )
                                                    share = visit( comes = moments-dive - '2.5'
                                                                   there = moments-dive + 6
                                                                   goes  = moments-leave + 4
                                                                   gone  = moments-leave + '10.5'
                                                                   time  = time ) ) )
                          time = time
                          near = near ).
    result-focus = exp( mix( a     = log( nmax( val1 = 20
                                                val2 = size( to_swarm ) ) )
                             b     = log( size( to_page ) )
                             share = ease( from = '0.55'
                                           till = '0.98'
                                           time = near ) ) ).
  ENDMETHOD.


  METHOD shaken.
    " Nobody holds a camera perfectly still
    DATA(strength) = '0.001' * ( 1 - '0.6' * near ).
    DATA(right) = sin( time * '0.83' ) + '0.6' * sin( time * '2.13' + 1 ).
    DATA(up) = sin( time * '1.07' + 2 ) + half * sin( time * '2.71' ).
    result = unit( plus( a = look b = VALUE #( x = right * strength
                                               y = up * strength ) ) ).
  ENDMETHOD.


  METHOD expose.
    " A dense knot of lights is too bright: the iris closes a little
    DATA(opening) = tan( zoom * degree / 2 ) * far.
    DATA(filled) = look-width * look-height / ( opening * opening ) / '0.16'.
    DATA(need) = limited( value = filled ** '0.6'
                          low   = half
                          high  = '1.15' ).
    iris = iris + ( need - iris ) * '0.09'.
  ENDMETHOD.


  METHOD settle.
    DATA(clock) = mix( a     = 1
                       b     = lcl_screenplay=>pace->value( time )
                       share = '0.94' ).
    rush = mix( a     = rush
                b     = limited( value = look-effort / 15
                                 low   = 0
                                 high  = 1 ) * clock
                share = patience ).
    closeness = mix( a     = closeness
                     b     = mix( a     = nmin( val1 = 95 / far
                                                val2 = 1 )
                                  b     = 1
                                  share = near )
                     share = patience ).
    side = mix( a     = side
                b     = limited( value = to_the_right / far * '1.1'
                                 low   = '-0.8'
                                 high  = '0.8' ) * ( 1 - near )
                share = patience ).
  ENDMETHOD.


  METHOD angle.
    result = mix( a     = zoom
                  b     = by_hand->value( time )
                  share = nmax( val1 = 1 - ease( from = 3
                                                 till = 9
                                                 time = time )
                                val2 = ease( from = 46
                                             till = 56
                                             time = time ) ) ).
  ENDMETHOD.


  METHOD brightness.
    result = loud_at->value( time )
           * mix( a     = iris
                  b     = 1
                  share = nmax( val1 = visit( comes = 48
                                              there = 57
                                              goes  = 71
                                              gone  = 76
                                              time  = time )
                                val2 = ease( from = 88
                                             till = 92
                                             time = time ) ) ).
  ENDMETHOD.


  METHOD frame.
    DATA(moments) = lcl_screenplay=>moments.
    DATA(stand) = stand_at->place( time ).
    DATA(middle) = middle( share ).
    DATA(heart) = heart( share ).
    DATA(far) = size( minus( a = middle b = stand ) ).
    DATA(near) = visit( comes = moments-dive
                        there = moments-inside + '1.5'
                        goes  = moments-leave + '0.1'
                        gone  = moments-wide
                        time  = time ).
    DATA(gust) = visit( comes = moments-gust - '0.6'
                        there = moments-gust + 1
                        goes  = moments-gust + '3.6'
                        gone  = moments-gust + 9
                        time  = time ).

    DATA(seen) = atan( nmax( val1 = look-width * '1.42'
                             val2 = look-height * '3.3' ) / far ).
    follow( goal = goal( time   = time
                         stand  = stand
                         middle = middle )
            wish = limited( value = 2 * seen / degree
                            low   = 33
                            high  = 45 ) ).
    expose( far ).
    settle( time         = time
            near         = near
            far          = far
            to_the_right = middle-x - stand-x ).
    DATA(view) = view( time  = time
                       near  = near
                       stand = stand
                       heart = heart ).
    DATA(place) = way->at( time ).

    " In the order of names( )
    result = VALUE #(
      ( own_time )
      ( heart-x ) ( heart-y ) ( heart-z )
      ( view-eye-x ) ( view-eye-y ) ( view-eye-z )
      ( view-look-x ) ( view-look-y ) ( view-look-z )
      ( '0.011' * sin( time * '0.21' + 1 ) * ( 1 - near ) * ( 1 - ease( from = 81
                                                                        till = 89
                                                                        time = time ) ) )
      ( angle( time ) ) ( view-focus ) ( near )
      ( brightness( time ) )
      ( dusk_at->value( time ) ) ( warm_at->value( time ) ) ( glow_at->value( time ) )
      ( visit( comes = 0
               there = 3
               goes  = lcl_screenplay=>duration - '2.8'
               gone  = lcl_screenplay=>duration - '0.3'
               time  = time ) )
      ( gust ) ( drift )
      ( visit( comes = moments-land + '0.4'
               there = moments-land + '3.2'
               goes  = moments-leave
               gone  = moments-leave + '2.6'
               time  = time ) )
      ( visit( comes = moments-land - 4
               there = moments-land + 3
               goes  = moments-leave
               gone  = moments-leave + 4
               time  = time ) )
      ( train_at->value( time ) )
      ( rush ) ( closeness ) ( side )
      ( place-x ) ( place-z ) ).

    own_time = own_time + lcl_screenplay=>pace->value( time + half / lcl_screenplay=>ticks ) / lcl_screenplay=>ticks.
    drift = drift + ( 1 + 26 * gust ) / lcl_screenplay=>ticks.
  ENDMETHOD.


  METHOD banner.
    DATA(eye) = stand_at->place( time ).
    DATA(ahead) = unit( VALUE #( x = aim-x + pan-x * '1.2' - eye-x
                                 z = aim-z - eye-z ) ).
    " 7.6 percent of the height of the picture
    result-em = 2 * far_shore * tan( by_hand->value( time ) * degree / 2 ) * '0.076'.
    result-place = VALUE #( x = eye-x + ahead-x * far_shore
                            y = eye-y + result-em * '0.42'
                            z = eye-z + ahead-z * far_shore ).
    result-right = VALUE #( x = - ahead-z
                            z = ahead-x ).
  ENDMETHOD.


  METHOD memory_size.
    result = 14.
  ENDMETHOD.


  METHOD save.
    memory->keep_vector( aim ).
    memory->keep_vector( pan ).
    memory->keep( zoom ).
    memory->keep( zooming ).
    memory->keep( iris ).
    memory->keep( own_time ).
    memory->keep( drift ).
    memory->keep( rush ).
    memory->keep( closeness ).
    memory->keep( side ).
  ENDMETHOD.


  METHOD load.
    aim = memory->recall_vector( 1000 ).
    pan = memory->recall_vector( 1000 ).
    zoom = memory->recall( low  = 20
                           high = 60 ).
    zooming = memory->recall( low  = -100
                              high = 100 ).
    iris = memory->recall( low  = 0
                           high = 2 ).
    own_time = memory->recall( low  = 0
                               high = CONV f( lcl_screenplay=>duration ) ).
    drift = memory->recall( low  = 0
                            high = 4000 ).
    rush = memory->recall( low  = 0
                           high = 1 ).
    closeness = memory->recall( low  = 0
                                high = 1 ).
    side = memory->recall( low  = -1
                           high = 1 ).
  ENDMETHOD.

ENDCLASS.


"! 2027 is not a shape the lights are put into. It is the way the swarm takes when
"! it leaves: one single line, 2-0-2-7, and from the foot of the seven on to the
"! horizon.
CLASS lcl_number DEFINITION INHERITING FROM lcl_space FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_point,
        place TYPE ty_vector,
        "! How much this piece belongs to the number
        ink   TYPE f,
      END OF ty_point,
      ty_points TYPE STANDARD TABLE OF ty_point WITH EMPTY KEY.

    CONSTANTS:
      BEGIN OF horizon,
        x TYPE f VALUE 16,
        y TYPE f VALUE '6.5',
        z TYPE f VALUE -1500,
      END OF horizon.

    "! Seconds from the first point to the last one
    DATA seconds TYPE f READ-ONLY.
    "! Places at equal intervals of time
    DATA points TYPE ty_points READ-ONLY.

    METHODS constructor.

  PRIVATE SECTION.
    CONSTANTS:
      stops TYPE i VALUE 512,
      "! Left edges of the digits. All strokes are counted in heights of the number.
      BEGIN OF edge,
        first_two  TYPE f VALUE '-1.60',
        zero       TYPE f VALUE '-0.72',
        second_two TYPE f VALUE '0.18',
        seven      TYPE f VALUE '1.02',
      END OF edge.

    DATA line TYPE ty_points.

    METHODS write_number.

    METHODS write_two
      IMPORTING
        left TYPE f
        deep TYPE f.

    METHODS write_zero.
    METHODS write_seven.
    METHODS fly_to_horizon.

    "! Bezier curve
    METHODS stroke
      IMPORTING
        from     TYPE ty_vector
        leaving  TYPE ty_vector
        arriving TYPE ty_vector
        till     TYPE ty_vector
        ink      TYPE f
        steps    TYPE i DEFAULT 48.

    "! Part of an ellipse, angles in degrees
    METHODS arc
      IMPORTING
        middle TYPE ty_vector
        width  TYPE f
        height TYPE f
        from   TYPE f
        till   TYPE f
        deeper TYPE f
        steps  TYPE i.

    METHODS hang_up.

    "! @parameter result | Second for every point of the line
    METHODS timetable
      RETURNING
        VALUE(result) TYPE ty_numbers.

    METHODS set_points.
    METHODS soften.
ENDCLASS.


CLASS lcl_number IMPLEMENTATION.

  METHOD constructor.
    super->constructor( ).
    write_number( ).
    hang_up( ).
    fly_to_horizon( ).
    set_points( ).
    DO 6 TIMES.
      soften( ).
    ENDDO.
  ENDMETHOD.


  METHOD write_number.
    " Out of the cloud
    stroke( from     = VALUE #( x = '-2.75' y = '0.78' z = '-0.10' )
            leaving  = VALUE #( x = '-2.3' y = '0.62' z = '-0.05' )
            arriving = VALUE #( x = '-1.72' y = '0.12' z = '0.05' )
            till     = VALUE #( x = edge-first_two + '0.0278' y = '0.725' )
            ink      = 0 ).
    write_two( left = edge-first_two
               deep = 0 ).
    stroke( from     = VALUE #( x = edge-first_two + '0.60' z = '0.02' )
            leaving  = VALUE #( x = edge-first_two + '0.74' z = '0.02' )
            arriving = VALUE #( x = edge-zero + '0.12' y = '0.012' z = '0.06' )
            till     = VALUE #( x = edge-zero + '0.31' y = '0.012' z = '0.06' )
            ink      = half / 2 ).
    write_zero( ).
    write_two( left = edge-second_two
               deep = '0.02' ).
    write_seven( ).
  ENDMETHOD.


  METHOD write_two.
    arc( middle = VALUE #( x = left + '0.31' y = '0.685' z = deep )
         width  = '0.285'
         height = '0.29'
         from   = 172
         till   = -32
         deeper = '0.04'
         steps  = 72 ).
    stroke( from     = VALUE #( x = left + '0.5517' y = '0.5313' z = deep + '0.04' )
            leaving  = VALUE #( x = left + '0.46' y = '0.383' z = deep + '0.05' )
            arriving = VALUE #( x = left + '0.15' y = '0.20' z = deep + '0.06' )
            till     = VALUE #( x = left + '0.045' y = '0.075' z = deep + '0.05' )
            ink      = 1 ).
    stroke( from     = VALUE #( x = left + '0.045' y = '0.075' z = deep + '0.05' )
            leaving  = VALUE #( x = left y = '0.021' z = deep + '0.05' )
            arriving = VALUE #( x = left + '0.03' z = deep + '0.05' )
            till     = VALUE #( x = left + '0.09' z = deep + '0.05' )
            ink      = 1
            steps    = 16 ).
    stroke( from     = VALUE #( x = left + '0.09' z = deep + '0.05' )
            leaving  = VALUE #( x = left + '0.28' z = deep + '0.04' )
            arriving = VALUE #( x = left + '0.42' z = deep + '0.03' )
            till     = VALUE #( x = left + '0.60' z = deep + '0.02' )
            ink      = 1 ).
  ENDMETHOD.


  METHOD write_zero.
    arc( middle = VALUE #( x = edge-zero + '0.31' y = '0.492' z = '0.06' )
         width  = '0.29'
         height = '0.48'
         from   = -90
         till   = 270
         deeper = '-0.10'
         steps  = 140 ).
    stroke( from     = VALUE #( x = edge-zero + '0.31' y = '0.012' z = '-0.04' )
            leaving  = VALUE #( x = edge-zero + '0.68' y = '0.012' z = '-0.06' )
            arriving = VALUE #( x = edge-second_two - '0.045' y = '0.30' z = '-0.10' )
            till     = VALUE #( x = edge-second_two + '0.0278' y = '0.725' z = '0.02' )
            ink      = 0 ).
  ENDMETHOD.


  METHOD write_seven.
    stroke( from     = VALUE #( x = edge-second_two + '0.60' z = '0.04' )
            leaving  = VALUE #( x = edge-second_two + '0.98' )
            arriving = VALUE #( x = edge-seven - '0.36' y = '0.965' z = '-0.08' )
            till     = VALUE #( x = edge-seven y = '0.965' )
            ink      = 0 ).
    stroke( from     = VALUE #( x = edge-seven y = '0.965' )
            leaving  = VALUE #( x = edge-seven + '0.2' y = '0.965' )
            arriving = VALUE #( x = edge-seven + '0.4' y = '0.965' z = '0.02' )
            till     = VALUE #( x = edge-seven + '0.53' y = '0.965' z = '0.02' )
            ink      = 1 ).
    stroke( from     = VALUE #( x = edge-seven + '0.53' y = '0.965' z = '0.02' )
            leaving  = VALUE #( x = edge-seven + '0.625' y = '0.965' z = '0.02' )
            arriving = VALUE #( x = edge-seven + '0.60' y = '0.90' z = '0.02' )
            till     = VALUE #( x = edge-seven + '0.555' y = '0.83' z = '0.02' )
            ink      = 1
            steps    = 16 ).
    stroke( from     = VALUE #( x = edge-seven + '0.555' y = '0.83' z = '0.02' )
            leaving  = VALUE #( x = edge-seven + '0.40' y = '0.58' z = '0.02' )
            arriving = VALUE #( x = edge-seven + '0.26' y = '0.28' )
            till     = VALUE #( x = edge-seven + '0.20' z = '-0.05' )
            ink      = 1 ).
  ENDMETHOD.


  METHOD hang_up.
    " Out of the drawing, into the sky
    LOOP AT line ASSIGNING FIELD-SYMBOL(<point>).
      <point>-place = plus( a = CORRESPONDING #( lcl_camera=>number )
                            b = scaled( a  = <point>-place
                                        by = lcl_camera=>number-height ) ).
    ENDLOOP.
  ENDMETHOD.


  METHOD fly_to_horizon.
    DATA(foot) = line[ lines( line ) ]-place.
    DATA(away) = VALUE ty_vector( x = -22 y = '7.5' z = -330 ).

    stroke( from     = foot
            leaving  = VALUE #( x = foot-x - '2.2' y = foot-y - '9.5' z = foot-z - 14 )
            arriving = VALUE #( x = foot-x - 34 y = '6.2' z = foot-z - 60 )
            till     = away
            ink      = half
            steps    = 90 ).
    stroke( from     = away
            leaving  = VALUE #( x = -12 y = '8.6' z = -560 )
            arriving = VALUE #( x = horizon-x y = 8 z = -900 )
            till     = horizon
            ink      = half
            steps    = 60 ).
  ENDMETHOD.


  METHOD stroke.
    " The first point of a stroke is the last one of the stroke before
    IF line IS INITIAL.
      APPEND VALUE #( place = from
                      ink   = ink ) TO line.
    ENDIF.
    DO steps TIMES.
      DATA(k) = CONV f( sy-index ) / steps.
      DATA(rest) = 1 - k.
      DATA(place) = plus( a = scaled( a  = from
                                      by = rest * rest * rest )
                          b = scaled( a  = leaving
                                      by = 3 * rest * rest * k ) ).
      place = plus( a = place b = scaled( a  = arriving
                                          by = 3 * rest * k * k ) ).
      place = plus( a = place b = scaled( a  = till
                                          by = k * k * k ) ).
      APPEND VALUE #( place = place
                      ink   = ink ) TO line.
    ENDDO.
  ENDMETHOD.


  METHOD arc.
    DO steps TIMES.
      DATA(share) = CONV f( sy-index ) / steps.
      DATA(angle) = mix( a     = from
                         b     = till
                         share = share ) * pi / 180.
      APPEND VALUE #( place = VALUE #( x = middle-x + width * cos( angle )
                                       y = middle-y + height * sin( angle )
                                       z = middle-z + deeper * share )
                      ink   = 1 ) TO line.
    ENDDO.
  ENDMETHOD.


  METHOD timetable.
    " The lights fly slowly on the strokes and hurry between them
    DATA(second) = CONV f( 0 ).
    DATA(before) = line[ 1 ].
    LOOP AT line INTO DATA(point).
      DATA(ink) = nmin( val1 = point-ink
                        val2 = before-ink ).
      DATA(speed) = COND f( WHEN point-place-z < lcl_camera=>number-z - 6
                            THEN 34 + '0.16' * ( lcl_camera=>number-z - point-place-z )
                            WHEN ink = 1 THEN 33
                            WHEN ink > 0 THEN 50
                            ELSE 82 ).
      second = second + size( minus( a = point-place b = before-place ) ) / speed.
      APPEND second TO result.
      before = point.
    ENDLOOP.
  ENDMETHOD.


  METHOD set_points.
    DATA(times) = timetable( ).
    seconds = times[ lines( times ) ].

    DATA(piece) = 1.
    DO stops TIMES.
      DATA(time) = seconds * ( sy-index - 1 ) / ( stops - 1 ).
      WHILE piece < lines( line ) - 1 AND times[ piece + 1 ] < time.
        piece = piece + 1.
      ENDWHILE.
      DATA(start) = line[ piece ].
      DATA(end) = line[ piece + 1 ].
      DATA(share) = limited( value = ( time - times[ piece ] ) / ( times[ piece + 1 ] - times[ piece ] )
                             low   = 0
                             high  = 1 ).
      APPEND VALUE #( place = mix_vectors( a     = start-place
                                           b     = end-place
                                           share = share )
                      ink   = mix( a     = start-ink
                                   b     = end-ink
                                   share = share ) ) TO points.
    ENDDO.
  ENDMETHOD.


  METHOD soften.
    " No corners in brightness and depth
    DATA(old) = points.
    LOOP AT points ASSIGNING FIELD-SYMBOL(<point>) FROM 2 TO lines( points ) - 1.
      DATA(index) = sy-tabix.
      DATA(before) = old[ index - 1 ].
      DATA(after) = old[ index + 1 ].
      <point>-ink = ( before-ink + 2 * <point>-ink + after-ink ) / 4.
      <point>-place-z = ( before-place-z + 2 * <point>-place-z + after-place-z ) / 4.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


"! The text whose characters are the birds of the swarm, and what we read in it.
"! METHOD look_ahead and METHOD fly_on are word for word those of lcl_swarm.
CLASS lcl_code DEFINITION FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CONSTANTS:
      "! What a line in the light has to say
      BEGIN OF kind,
        condition   TYPE i VALUE 0,
        truth       TYPE i VALUE 1,
        consequence TYPE i VALUE 2,
      END OF kind.

    CONSTANTS:
      "! Then the light runs down through the rule and the text comes alive
      BEGIN OF run,
        from TYPE string VALUE `METHOD fly_on.`,
        till TYPE string VALUE `ENDMETHOD.`,
        at   TYPE f VALUE '64.35',
        "! Seconds per line
        line TYPE f VALUE '0.135',
      END OF run.

    TYPES:
      "! A line, and when it lights up
      BEGIN OF ty_row,
        text TYPE string,
        at   TYPE f,
        kind TYPE i,
      END OF ty_row,
      ty_rows TYPE STANDARD TABLE OF ty_row WITH EMPTY KEY.

    CLASS-METHODS text
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS rows
      RETURNING
        VALUE(result) TYPE ty_rows.

    CLASS-METHODS directions
      RETURNING
        VALUE(result) TYPE string.

  PRIVATE SECTION.
    CLASS-METHODS types
      RETURNING
        VALUE(result) TYPE string_table.

    CLASS-METHODS attributes_and_methods
      RETURNING
        VALUE(result) TYPE string_table.

    CLASS-METHODS beginning
      RETURNING
        VALUE(result) TYPE string_table.

    CLASS-METHODS rule
      RETURNING
        VALUE(result) TYPE string_table.

    CLASS-METHODS first_effects
      RETURNING
        VALUE(result) TYPE string_table.

    CLASS-METHODS more_effects
      RETURNING
        VALUE(result) TYPE string_table.

    CLASS-METHODS arithmetic
      RETURNING
        VALUE(result) TYPE string_table.
ENDCLASS.


CLASS lcl_code IMPLEMENTATION.

  METHOD text.
    DATA(lines) = VALUE string_table( ( LINES OF types( ) )
                                      ( LINES OF attributes_and_methods( ) )
                                      ( LINES OF beginning( ) )
                                      ( LINES OF rule( ) )
                                      ( LINES OF first_effects( ) )
                                      ( LINES OF more_effects( ) )
                                      ( LINES OF arithmetic( ) ) ).
    result = concat_lines_of( table = lines
                              sep   = |\n| ).
  ENDMETHOD.


  METHOD rows.
    " Three truths, one condition, and what follows
    result = VALUE #( ( text = `popular   =`    at = '61.1'  kind = kind-truth )
                      ( text = `connected =`    at = '61.7'  kind = kind-truth )
                      ( text = `patched   =`    at = '62.3'  kind = kind-truth )
                      ( text = `IF popular`     at = '62.95' kind = kind-condition )
                      ( text = `  fly_on( ).`   at = '63.95' kind = kind-consequence ) ).
  ENDMETHOD.


  METHOD directions.
    result = lcl_json=>object( VALUE #(
      ( name  = `method`
        value = lcl_json=>text( `METHOD look_ahead.` ) )
      ( name  = `centre`
        value = `6` )
      ( name  = `rows`
        value = lcl_json=>list( VALUE #(
          FOR row IN rows( )
          ( lcl_json=>list( VALUE #( ( lcl_json=>text( row-text ) )
                                     ( lcl_json=>number( row-at ) )
                                     ( |{ row-kind }| ) ) ) ) ) ) )
      ( name  = `run`
        value = lcl_json=>object( VALUE #(
          ( name  = `from`
            value = lcl_json=>text( run-from ) )
          ( name  = `till`
            value = lcl_json=>text( run-till ) )
          ( name  = `at`
            value = lcl_json=>number( run-at ) )
          ( name  = `line`
            value = lcl_json=>number( run-line ) ) ) ) ) ) ).
  ENDMETHOD.


  METHOD types.
    result = VALUE #(
      ( `CLASS zcl_swarm DEFINITION` )
      ( `  PUBLIC` )
      ( `  FINAL` )
      ( `  CREATE PUBLIC.` )
      ( `` )
      ( `  PUBLIC SECTION.` )
      ( `    TYPES:` )
      ( `      BEGIN OF ENUM ty_effect,` )
      ( `        wave,` )
      ( `        migration,` )
      ( `        scouting,` )
      ( `        guarding,` )
      ( `        parting,` )
      ( `        stepping,` )
      ( `        tiling,` )
      ( `        breeze,` )
      ( `        braiding,` )
      ( `        cloning,` )
      ( `        renaming,` )
      ( `        starlight,` )
      ( `      END OF ENUM ty_effect.` )
      ( `` )
      ( `    TYPES:` )
      ( `      BEGIN OF ty_topic,` )
      ( `        at     TYPE i,` )
      ( `        name   TYPE string,` )
      ( `        effect TYPE ty_effect,` )
      ( `      END OF ty_topic,` )
      ( `      ty_topics TYPE SORTED TABLE OF ty_topic WITH UNIQUE KEY at.` )
      ( `` )
      ( `    TYPES:` )
      ( `      BEGIN OF ty_vector,` )
      ( `        x TYPE f,` )
      ( `        y TYPE f,` )
      ( `        z TYPE f,` )
      ( `      END OF ty_vector.` )
      ( `` )
      ( `    TYPES:` )
      ( `      BEGIN OF ty_node,` )
      ( `        id       TYPE i,` )
      ( `        home     TYPE ty_vector,` )
      ( `        position TYPE ty_vector,` )
      ( `        speed    TYPE ty_vector,` )
      ( `        force    TYPE ty_vector,` )
      ( `        light    TYPE f,` )
      ( `      END OF ty_node,` )
      ( `      ty_nodes TYPE SORTED TABLE OF ty_node WITH UNIQUE KEY id.` )
      ( `` )
      ( `    TYPES:` )
      ( `      BEGIN OF ty_spring,` )
      ( `        a      TYPE i,` )
      ( `        b      TYPE i,` )
      ( `        length TYPE f,` )
      ( `        grip   TYPE f,` )
      ( `        drag   TYPE f,` )
      ( `      END OF ty_spring,` )
      ( `      ty_springs TYPE STANDARD TABLE OF ty_spring WITH EMPTY KEY.` )
      ( `` )
      ( `    TYPES:` )
      ( `      BEGIN OF ty_project,` )
      ( `        stars   TYPE i,` )
      ( `        release TYPE i,` )
      ( `      END OF ty_project.` )
      ( `` )
      ( `    METHODS constructor` )
      ( `      IMPORTING` )
      ( `        mcp_server TYPE REF TO object.` )
      ( `` )
      ( `    METHODS gather` )
      ( `      IMPORTING` )
      ( `        swarm   TYPE ty_nodes` )
      ( `        springs TYPE ty_springs.` )
      ( `` )
      ( `    METHODS fly` )
      ( `      RETURNING` )
      ( `        VALUE(result) TYPE ty_nodes.` )
      ( `` ) ).
  ENDMETHOD.


  METHOD attributes_and_methods.
    result = VALUE #(
      ( `  PRIVATE SECTION.` )
      ( `    CONSTANTS:` )
      ( `      step TYPE f VALUE '0.05',` )
      ( `      news TYPE f VALUE '30.0'.` )
      ( `` )
      ( `    DATA topics  TYPE ty_topics.` )
      ( `    DATA swarm   TYPE ty_nodes.` )
      ( `    DATA springs TYPE ty_springs.` )
      ( `    DATA second  TYPE f.` )
      ( `` )
      ( `    DATA abapgit    TYPE ty_project.` )
      ( `    DATA cap        TYPE ty_project.` )
      ( `    DATA mcp_server TYPE REF TO object.` )
      ( `` )
      ( `    DATA popular   TYPE abap_boolean.` )
      ( `    DATA connected TYPE abap_boolean.` )
      ( `    DATA patched   TYPE abap_boolean.` )
      ( `` )
      ( `    METHODS light_up` )
      ( `      IMPORTING` )
      ( `        topic         TYPE ty_topic` )
      ( `      RETURNING` )
      ( `        VALUE(result) TYPE ty_nodes.` )
      ( `` )
      ( `    METHODS take_sides` )
      ( `      IMPORTING` )
      ( `        topic         TYPE ty_topic` )
      ( `      RETURNING` )
      ( `        VALUE(result) TYPE ty_nodes.` )
      ( `` )
      ( `    METHODS fly_in_two_strands` )
      ( `      IMPORTING` )
      ( `        topic         TYPE ty_topic` )
      ( `      RETURNING` )
      ( `        VALUE(result) TYPE ty_nodes.` )
      ( `` )
      ( `    METHODS ride_the_wind` )
      ( `      IMPORTING` )
      ( `        topic         TYPE ty_topic` )
      ( `      RETURNING` )
      ( `        VALUE(result) TYPE ty_nodes.` )
      ( `` )
      ( `    METHODS set_off` )
      ( `      IMPORTING` )
      ( `        topic         TYPE ty_topic` )
      ( `      RETURNING` )
      ( `        VALUE(result) TYPE ty_nodes.` )
      ( `` )
      ( `    METHODS send_scouts` )
      ( `      IMPORTING` )
      ( `        topic         TYPE ty_topic` )
      ( `      RETURNING` )
      ( `        VALUE(result) TYPE ty_nodes.` )
      ( `` )
      ( `    METHODS stay_close` )
      ( `      IMPORTING` )
      ( `        topic         TYPE ty_topic` )
      ( `      RETURNING` )
      ( `        VALUE(result) TYPE ty_nodes.` )
      ( `` )
      ( `    METHODS work_in_steps` )
      ( `      IMPORTING` )
      ( `        topic         TYPE ty_topic` )
      ( `      RETURNING` )
      ( `        VALUE(result) TYPE ty_nodes.` )
      ( `` )
      ( `    METHODS show_tiles` )
      ( `      IMPORTING` )
      ( `        topic         TYPE ty_topic` )
      ( `      RETURNING` )
      ( `        VALUE(result) TYPE ty_nodes.` )
      ( `` )
      ( `    METHODS fly_a_copy` )
      ( `      IMPORTING` )
      ( `        topic         TYPE ty_topic` )
      ( `      RETURNING` )
      ( `        VALUE(result) TYPE ty_nodes.` )
      ( `` )
      ( `    METHODS show_stars` )
      ( `      IMPORTING` )
      ( `        topic         TYPE ty_topic` )
      ( `      RETURNING` )
      ( `        VALUE(result) TYPE ty_nodes.` )
      ( `` )
      ( `    METHODS look_ahead.` )
      ( `` )
      ( `    METHODS fly_on.` )
      ( `` )
      ( `    METHODS move.` )
      ( `` )
      ( `    METHODS soft` )
      ( `      IMPORTING` )
      ( `        pull          TYPE f` )
      ( `      RETURNING` )
      ( `        VALUE(result) TYPE f.` )
      ( `` )
      ( `    METHODS width` )
      ( `      IMPORTING` )
      ( `        gap           TYPE ty_vector` )
      ( `      RETURNING` )
      ( `        VALUE(result) TYPE f.` )
      ( `` )
      ( `    METHODS plus` )
      ( `      IMPORTING` )
      ( `        a             TYPE ty_vector` )
      ( `        b             TYPE ty_vector` )
      ( `      RETURNING` )
      ( `        VALUE(result) TYPE ty_vector.` )
      ( `` )
      ( `    METHODS minus` )
      ( `      IMPORTING` )
      ( `        a             TYPE ty_vector` )
      ( `        b             TYPE ty_vector` )
      ( `      RETURNING` )
      ( `        VALUE(result) TYPE ty_vector.` )
      ( `` )
      ( `    METHODS distance` )
      ( `      IMPORTING` )
      ( `        a             TYPE ty_vector` )
      ( `        b             TYPE ty_vector OPTIONAL` )
      ( `      RETURNING` )
      ( `        VALUE(result) TYPE f.` )
      ( `ENDCLASS.` ) ).
  ENDMETHOD.


  METHOD beginning.
    result = VALUE #(
      ( `` )
      ( `` )
      ( `` )
      ( `CLASS zcl_swarm IMPLEMENTATION.` )
      ( `` )
      ( `  METHOD constructor.` )
      ( `    me->mcp_server = mcp_server.` )
      ( `` )
      ( `    abapgit = VALUE #( stars = 2004 ).` )
      ( `    cap     = VALUE #( release = 10 ).` )
      ( `` )
      ( `    topics = VALUE #(` )
      ( `      ( at = 4  name = ``ABAP in VS Code + MCP``  effect = wave )` )
      ( `      ( at = 8  name = ``Vibing Steampunk``       effect = scouting )` )
      ( `      ( at = 12 name = ``ARC-1``                  effect = guarding )` )
      ( `      ( at = 16 name = ``stryker-abap``           effect = parting )` )
      ( `      ( at = 21 name = ``CAP 10``                 effect = braiding )` )
      ( `      ( at = 26 name = ``ABAP Processing Center`` effect = stepping )` )
      ( `      ( at = 31 name = ``Off-Stack ABAP``         effect = wave )` )
      ( `      ( at = 35 name = ``abap2UI5``               effect = tiling )` )
      ( `      ( at = 38 name = ``Clean Core Measurement`` effect = breeze )` )
      ( `      ( at = 73 name = ``Open Steamgate``         effect = cloning )` )
      ( `      ( at = 77 name = ``Business AI Platform``   effect = renaming )` )
      ( `      ( at = 80 name = ``abapGit > 2000 Stars``   effect = starlight )` )
      ( `      ( at = 82 name = ``ECC 2027``               effect = migration ) ).` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` )
      ( `  METHOD fly.` )
      ( `    second += step.` )
      ( `` )
      ( `    " No SELECT in this LOOP. We checked.` )
      ( `    LOOP AT topics INTO DATA(topic) WHERE at <= second.` )
      ( `      swarm = SWITCH #( topic-effect` )
      ( `                WHEN wave      THEN light_up( topic )` )
      ( `                WHEN scouting  THEN send_scouts( topic )` )
      ( `                WHEN guarding  THEN stay_close( topic )` )
      ( `                WHEN parting   THEN take_sides( topic )` )
      ( `                WHEN stepping  THEN work_in_steps( topic )` )
      ( `                WHEN tiling    THEN show_tiles( topic )` )
      ( `                WHEN breeze    THEN ride_the_wind( topic )` )
      ( `                WHEN braiding  THEN fly_in_two_strands( topic )` )
      ( `                WHEN cloning   THEN fly_a_copy( topic )` )
      ( `                WHEN renaming  THEN swarm` )
      ( `                WHEN starlight THEN show_stars( topic )` )
      ( `                WHEN migration THEN set_off( topic ) ).` )
      ( `    ENDLOOP.` )
      ( `` )
      ( `    look_ahead( ).` )
      ( `    move( ).` )
      ( `    result = swarm.` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` ) ).
  ENDMETHOD.


  METHOD rule.
    result = VALUE #(
      ( `  METHOD look_ahead.` )
      ( `    " The truth needs no wrapping.` )
      ( `    popular   = xsdbool( abapgit-stars > 2000 ).` )
      ( `    connected = xsdbool( mcp_server IS BOUND ).` )
      ( `    patched   = xsdbool( cap-release >= 10 ).` )
      ( `` )
      ( `    IF popular = abap_true AND connected = abap_true AND patched = abap_true.` )
      ( `      fly_on( ).` )
      ( `    ENDIF.` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` )
      ( `  METHOD fly_on.` )
      ( `    " Nobody leads. Everyone just watches the neighbours.` )
      ( `    LOOP AT springs INTO DATA(spring).` )
      ( `      ASSIGN swarm[ spring-a ] TO FIELD-SYMBOL(<bird>).` )
      ( `      ASSIGN swarm[ spring-b ] TO FIELD-SYMBOL(<neighbour>).` )
      ( `` )
      ( `      DATA(gap)   = minus( a = <neighbour>-position b = <bird>-position ).` )
      ( `      DATA(drift) = minus( a = <neighbour>-speed    b = <bird>-speed ).` )
      ( `      DATA(pull)  = spring-grip * soft( 1 - spring-length / width( gap ) ).` )
      ( `` )
      ( `      " Not too far, not too close, and all on the same course.` )
      ( `      DATA(push)  = VALUE ty_vector(` )
      ( `        x = pull * gap-x + spring-drag * drift-x` )
      ( `        y = pull * gap-y + spring-drag * drift-y` )
      ( `        z = pull * gap-z + spring-drag * drift-z ).` )
      ( `` )
      ( `      <bird>-force      = plus( a = <bird>-force b = push ).` )
      ( `      <neighbour>-force = minus( a = <neighbour>-force b = push ).` )
      ( `    ENDLOOP.` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` ) ).
  ENDMETHOD.


  METHOD first_effects.
    result = VALUE #(
      ( `  METHOD gather.` )
      ( `    me->swarm   = swarm.` )
      ( `    me->springs = springs.` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` )
      ( `  METHOD light_up.` )
      ( `    " Good news travels from neighbour to neighbour.` )
      ( `    result = VALUE #(` )
      ( `      FOR node IN swarm` )
      ( `      LET age = second - topic-at - distance( node-home ) / news` )
      ( `      IN ( VALUE #( BASE node` )
      ( `             light = COND #( WHEN age > 0` )
      ( `                             THEN 1 + 6 * exp( - age )` )
      ( `                             ELSE node-light ) ) ) ).` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` )
      ( `  METHOD take_sides.` )
      ( `    " True or false. It can be that simple.` )
      ( `    DATA(age) = second - topic-at.` )
      ( `` )
      ( `    result = VALUE #(` )
      ( `      FOR node IN swarm` )
      ( `      LET side = sign( node-position-x )` )
      ( `      IN ( VALUE #( BASE node` )
      ( `             light   = 1 + side / 2` )
      ( `             speed-x = node-speed-x + 20 * exp( - age ) * side * step ) ) ).` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` )
      ( `  METHOD fly_in_two_strands.` )
      ( `    " Node.js and Java: two strands, one model.` )
      ( `    DATA(age) = second - topic-at.` )
      ( `` )
      ( `    result = VALUE #(` )
      ( `      FOR node IN swarm` )
      ( `      LET turn   = node-position-x / 12 - age` )
      ( `          strand = COND f( WHEN node-id MOD 2 = 0 THEN 1 ELSE -1 )` )
      ( `      IN ( VALUE #( BASE node` )
      ( `             speed-y = node-speed-y + strand * sin( turn ) * step` )
      ( `             speed-z = node-speed-z + strand * cos( turn ) * step ) ) ).` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` )
      ( `  METHOD ride_the_wind.` )
      ( `    " Lean into it for a moment, then let it carry you.` )
      ( `    DATA(gust) = 42 * exp( - ( second - topic-at ) / 4 ).` )
      ( `` )
      ( `    result = VALUE #(` )
      ( `      FOR node IN swarm` )
      ( `      ( VALUE #( BASE node` )
      ( `          speed-x = node-speed-x - gust * step` )
      ( `          speed-y = node-speed-y - gust / 6 * step ) ) ).` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` )
      ( `  METHOD show_stars.` )
      ( `    " Two thousand, and each one was given by hand.` )
      ( `    DATA(night) = second - topic-at.` )
      ( `` )
      ( `    result = VALUE #(` )
      ( `      FOR node IN swarm` )
      ( `      ( VALUE #( BASE node` )
      ( `          light = node-light + abs( sin( night + node-id ) ) ) ) ).` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` )
      ( `  METHOD set_off.` )
      ( `    " Those who are next to the exit go first.` )
      ( `    result = VALUE #(` )
      ( `      FOR node IN swarm` )
      ( `      LET wait = distance( node-home ) / news` )
      ( `      IN ( VALUE #( BASE node` )
      ( `             speed-z = COND #( WHEN second - topic-at > wait` )
      ( `                               THEN node-speed-z - 9 * step` )
      ( `                               ELSE node-speed-z ) ) ) ).` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` ) ).
  ENDMETHOD.


  METHOD more_effects.
    result = VALUE #(
      ( `  METHOD send_scouts.` )
      ( `    " A few go ahead on their own and come back with news.` )
      ( `    DATA(age) = second - topic-at.` )
      ( `` )
      ( `    result = VALUE #(` )
      ( `      FOR node IN swarm` )
      ( `      LET away = 9 * cos( age ) * exp( - age / 4 )` )
      ( `      IN ( VALUE #( BASE node` )
      ( `             speed-x = COND #( WHEN node-id MOD 12 = 0` )
      ( `                               THEN node-speed-x + away * step` )
      ( `                               ELSE node-speed-x ) ) ) ).` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` )
      ( `  METHOD work_in_steps.` )
      ( `    " If a step fails, it starts again there, not at the first.` )
      ( `    DATA(calm) = exp( - ( second - topic-at ) / 3 ).` )
      ( `` )
      ( `    result = VALUE #(` )
      ( `      FOR node IN swarm` )
      ( `      LET level = 8 * floor( node-home-y / 8 ) + 4` )
      ( `      IN ( VALUE #( BASE node` )
      ( `             speed-y = node-speed-y` )
      ( `                     + calm * step * ( level - node-position-y ) ) ) ).` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` )
      ( `  METHOD stay_close.` )
      ( `    " Only reading, unless someone allows more.` )
      ( `    DATA(care) = exp( - ( second - topic-at ) / 3 ).` )
      ( `` )
      ( `    result = VALUE #(` )
      ( `      FOR node IN swarm` )
      ( `      ( VALUE #( BASE node` )
      ( `          speed-x = node-speed-x - care * step * node-position-x` )
      ( `          speed-z = node-speed-z - care * step * node-position-z ) ) ).` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` )
      ( `  METHOD show_tiles.` )
      ( `    " A whole screen, and all of it in ABAP.` )
      ( `    DATA(age) = second - topic-at.` )
      ( `` )
      ( `    result = VALUE #(` )
      ( `      FOR node IN swarm` )
      ( `      LET column = floor( node-position-x / 11 )` )
      ( `          row    = floor( node-position-y / 9 )` )
      ( `      IN ( VALUE #( BASE node` )
      ( `             light = COND #( WHEN age > abs( column + row ) / 4` )
      ( `                             THEN 1 + 2 * exp( - age )` )
      ( `                             ELSE node-light ) ) ) ).` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` )
      ( `  METHOD fly_a_copy.` )
      ( `    " The same swarm once more, this time on its own.` )
      ( `    DATA(away) = 12 * exp( - ( second - topic-at ) / 3 ).` )
      ( `` )
      ( `    result = VALUE #(` )
      ( `      FOR node IN swarm` )
      ( `      ( VALUE #( BASE node` )
      ( `          speed-x = COND #( WHEN node-id MOD 4 = 0` )
      ( `                            THEN node-speed-x + away * step` )
      ( `                            ELSE node-speed-x ) ) ) ).` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` ) ).
  ENDMETHOD.


  METHOD arithmetic.
    result = VALUE #(
      ( `  METHOD move.` )
      ( `    LOOP AT swarm ASSIGNING FIELD-SYMBOL(<node>).` )
      ( `      <node>-speed-x += <node>-force-x * step.` )
      ( `      <node>-speed-y += <node>-force-y * step.` )
      ( `      <node>-speed-z += <node>-force-z * step.` )
      ( `` )
      ( `      <node>-position-x += <node>-speed-x * step.` )
      ( `      <node>-position-y += <node>-speed-y * step.` )
      ( `      <node>-position-z += <node>-speed-z * step.` )
      ( `      CLEAR <node>-force.` )
      ( `    ENDLOOP.` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` )
      ( `  METHOD soft.` )
      ( `    result = nmax( val1 = '-1.6'` )
      ( `                   val2 = nmin( val1 = '0.4'` )
      ( `                                val2 = pull ) ).` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` )
      ( `  METHOD width.` )
      ( `    result = distance( gap ) + '0.000001'.` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` )
      ( `  METHOD plus.` )
      ( `    result = VALUE #( x = a-x + b-x` )
      ( `                      y = a-y + b-y` )
      ( `                      z = a-z + b-z ).` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` )
      ( `  METHOD minus.` )
      ( `    result = VALUE #( x = a-x - b-x` )
      ( `                      y = a-y - b-y` )
      ( `                      z = a-z - b-z ).` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `` )
      ( `  METHOD distance.` )
      ( `    result = sqrt( ( a-x - b-x ) ** 2` )
      ( `                 + ( a-y - b-y ) ** 2` )
      ( `                 + ( a-z - b-z ) ** 2 ).` )
      ( `  ENDMETHOD.` )
      ( `` )
      ( `ENDCLASS.` ) ).
  ENDMETHOD.

ENDCLASS.


"! D major, slow. Every topic announces itself with three notes; what follows is
"! its own. ABAP writes the score, the browser plays it.
CLASS lcl_music DEFINITION INHERITING FROM lcl_space FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CLASS-METHODS score
      RETURNING
        VALUE(result) TYPE string.

  PRIVATE SECTION.
    TYPES:
      "! Dark and bright: up to which frequency we hear it, at the ends and in the middle
      BEGIN OF ty_chord,
        from   TYPE f,
        till   TYPE f,
        level  TYPE f,
        dark   TYPE f,
        bright TYPE f,
        rise   TYPE f,
        fall   TYPE f,
        notes  TYPE lcl_screenplay=>ty_notes,
      END OF ty_chord,
      ty_chords TYPE STANDARD TABLE OF ty_chord WITH EMPTY KEY.

    TYPES:
      "! Side: from -1 (left) to 1 (right)
      BEGIN OF ty_key,
        at    TYPE f,
        note  TYPE i,
        force TYPE f,
        side  TYPE f,
      END OF ty_key,
      ty_keys TYPE STANDARD TABLE OF ty_key WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_sweep,
        from    TYPE f,
        loudest TYPE f,
        till    TYPE f,
        level   TYPE f,
        bright  TYPE f,
      END OF ty_sweep,
      ty_sweeps TYPE STANDARD TABLE OF ty_sweep WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_chime,
        from  TYPE f,
        till  TYPE f,
        count TYPE f,
        level TYPE f,
      END OF ty_chime,
      ty_chimes TYPE STANDARD TABLE OF ty_chime WITH EMPTY KEY.

    TYPES:
      "! A deep drum, its pitch falls (Hz)
      BEGIN OF ty_boom,
        at    TYPE f,
        level TYPE f,
        from  TYPE f,
        till  TYPE f,
        long  TYPE f,
      END OF ty_boom,
      ty_booms TYPE STANDARD TABLE OF ty_boom WITH EMPTY KEY.

    CLASS-METHODS chords
      RETURNING
        VALUE(result) TYPE ty_chords.

    CLASS-METHODS piano
      RETURNING
        VALUE(result) TYPE ty_keys.

    CLASS-METHODS piano_of_topics
      RETURNING
        VALUE(result) TYPE ty_keys.

    "! One note for every truth, then the rule runs
    CLASS-METHODS piano_of_code
      RETURNING
        VALUE(result) TYPE ty_keys.

    CLASS-METHODS sweeps
      RETURNING
        VALUE(result) TYPE ty_sweeps.

    CLASS-METHODS chimes
      RETURNING
        VALUE(result) TYPE ty_chimes.

    CLASS-METHODS booms
      RETURNING
        VALUE(result) TYPE ty_booms.

    "! @parameter result | One list each: when, how loud
    CLASS-METHODS wind
      RETURNING
        VALUE(result) TYPE string_table.
ENDCLASS.


CLASS lcl_music IMPLEMENTATION.

  METHOD score.
    result = lcl_json=>object( VALUE #(
      ( name  = `chords`
        value = lcl_json=>list( VALUE #(
          FOR chord IN chords( )
          ( lcl_json=>list( VALUE #(
              ( lcl_json=>number( chord-from ) )
              ( lcl_json=>number( chord-till ) )
              ( lcl_json=>number( chord-level ) )
              ( lcl_json=>number( chord-dark ) )
              ( lcl_json=>number( chord-bright ) )
              ( lcl_json=>number( chord-rise ) )
              ( lcl_json=>number( chord-fall ) )
              ( lcl_json=>list( VALUE #( FOR note IN chord-notes
                                         ( |{ note }| ) ) ) ) ) ) ) ) ) )
      ( name  = `piano`
        value = lcl_json=>list( VALUE #(
          FOR key IN piano( )
          ( lcl_json=>numbers( VALUE #( ( key-at ) ( CONV f( key-note ) ) ( key-force ) ( key-side ) ) ) ) ) ) )
      ( name  = `booms`
        value = lcl_json=>list( VALUE #(
          FOR boom IN booms( )
          ( lcl_json=>numbers( VALUE #( ( boom-at ) ( boom-level ) ( boom-from ) ( boom-till ) ( boom-long ) ) ) ) ) ) )
      ( name  = `sweeps`
        value = lcl_json=>list( VALUE #(
          FOR sweep IN sweeps( )
          ( lcl_json=>numbers( VALUE #( ( sweep-from ) ( sweep-loudest ) ( sweep-till )
                                        ( sweep-level ) ( sweep-bright ) ) ) ) ) ) )
      ( name  = `chimes`
        value = lcl_json=>list( VALUE #(
          FOR chime IN chimes( )
          ( lcl_json=>numbers( VALUE #( ( chime-from ) ( chime-till ) ( chime-count ) ( chime-level ) ) ) ) ) ) )
      ( name  = `wind`
        value = lcl_json=>list( wind( ) ) ) ) ).
  ENDMETHOD.


  METHOD chords.
    result = VALUE #(
      ( from = '0.6'   till = '6.8'   level = '0.5'  dark = 400 bright = 640  rise = '4.5' fall = '3.5'
        notes = VALUE #( ( 38 ) ( 45 ) ( 52 ) ( 57 ) ) )
      ( from = '6.4'   till = '12.9'  level = '0.85' dark = 520 bright = 1600 rise = '1.6' fall = 3
        notes = VALUE #( ( 43 ) ( 50 ) ( 57 ) ( 59 ) ( 66 ) ) )
      ( from = '12.4'  till = 20      level = '0.92' dark = 540 bright = 1900 rise = '1.4' fall = '2.6'
        notes = VALUE #( ( 42 ) ( 50 ) ( 57 ) ( 62 ) ( 66 ) ( 69 ) ) )
      ( from = '19.6'  till = '26.4'  level = '0.88' dark = 520 bright = 1800 rise = '1.6' fall = '2.8'
        notes = VALUE #( ( 43 ) ( 50 ) ( 59 ) ( 62 ) ( 66 ) ( 69 ) ) )
      ( from = '25.4'  till = '30.2'  level = '0.62' dark = 420 bright = 1100 rise = '3.4' fall = '2.6'
        notes = VALUE #( ( 40 ) ( 47 ) ( 55 ) ( 59 ) ( 66 ) ) )
      ( from = '29.6'  till = '33.8'  level = '0.72' dark = 480 bright = 1100 rise = '2.6' fall = '2.6'
        notes = VALUE #( ( 42 ) ( 50 ) ( 57 ) ( 62 ) ) )
      ( from = '33.3'  till = '38.6'  level = '0.88' dark = 520 bright = 1700 rise = '1.5' fall = '2.8'
        notes = VALUE #( ( 43 ) ( 50 ) ( 59 ) ( 66 ) ( 69 ) ) )
      ( from = '38.2'  till = '44.4'  level = 1      dark = 540 bright = 2300 rise = '2.2' fall = '2.4'
        notes = VALUE #( ( 38 ) ( 45 ) ( 54 ) ( 57 ) ( 62 ) ( 66 ) ( 73 ) ) )
      ( from = '43.6'  till = '48.8'  level = '0.85' dark = 500 bright = 1300 rise = 2     fall = 3
        notes = VALUE #( ( 35 ) ( 42 ) ( 50 ) ( 57 ) ( 61 ) ) )
      ( from = '48.2'  till = '57.6'  level = 1      dark = 560 bright = 2600 rise = 6     fall = '2.6'
        notes = VALUE #( ( 33 ) ( 45 ) ( 52 ) ( 57 ) ( 62 ) ( 64 ) ( 71 ) ) )
      ( from = '58.6'  till = 67      level = '0.2'  dark = 900 bright = 1300 rise = 4     fall = '2.4'
        notes = VALUE #( ( 69 ) ( 74 ) ) )
      ( from = 60      till = 67      level = '0.26' dark = 330 bright = 420  rise = 4     fall = 2
        notes = VALUE #( ( 50 ) ( 57 ) ) )
      ( from = '67.5'  till = '73.4'  level = '0.95' dark = 500 bright = 2000 rise = '1.4' fall = 3
        notes = VALUE #( ( 35 ) ( 42 ) ( 47 ) ( 54 ) ( 62 ) ( 66 ) ) )
      ( from = '72.8'  till = '79.4'  level = '0.85' dark = 540 bright = 1500 rise = '2.2' fall = 3
        notes = VALUE #( ( 31 ) ( 43 ) ( 50 ) ( 55 ) ( 59 ) ( 66 ) ) )
      ( from = '78.8'  till = '85.2'  level = '0.8'  dark = 500 bright = 1500 rise = '2.2' fall = 3
        notes = VALUE #( ( 35 ) ( 42 ) ( 50 ) ( 54 ) ( 59 ) ( 66 ) ) )
      ( from = '84.8'  till = '89.4'  level = '0.9'  dark = 540 bright = 1700 rise = 2     fall = '2.4'
        notes = VALUE #( ( 40 ) ( 47 ) ( 55 ) ( 59 ) ( 64 ) ( 67 ) ) )
      ( from = 89      till = '93.4'  level = 1      dark = 600 bright = 2500 rise = 2     fall = '1.8'
        notes = VALUE #( ( 33 ) ( 45 ) ( 52 ) ( 57 ) ( 61 ) ( 64 ) ( 69 ) ) )
      ( from = 93      till = '99.6'  level = '1.05' dark = 700 bright = 3000 rise = '1.3' fall = 4
        notes = VALUE #( ( 26 ) ( 38 ) ( 45 ) ( 50 ) ( 54 ) ( 57 ) ( 62 ) ( 64 ) ( 69 ) ) )
      ( from = 99      till = '103.8' level = '0.66' dark = 480 bright = 1100 rise = '2.4' fall = '3.5'
        notes = VALUE #( ( 31 ) ( 43 ) ( 50 ) ( 57 ) ( 59 ) ( 66 ) ) )
      ( from = '103.2' till = '106.6' level = '0.52' dark = 380 bright = 620  rise = '2.4' fall = 2
        notes = VALUE #( ( 26 ) ( 38 ) ( 45 ) ( 54 ) ( 57 ) ) ) ).
  ENDMETHOD.


  METHOD piano.
    result = VALUE #(
      ( at = '3.2'   note = 57 force = '0.28' side = '-0.1' )
      ( LINES OF piano_of_topics( ) )
      ( at = '7.1'   note = 66 force = '0.34' side = 0 )
      ( at = '10.4'  note = 69 force = '0.3'  side = '0.2' )
      ( at = '14.2'  note = 78 force = '0.26' side = '-0.3' )
      ( at = '14.8'  note = 81 force = '0.24' side = '0.3' )
      ( at = '15.4'  note = 76 force = '0.24' side = '-0.1' )
      ( at = '18.4'  note = 74 force = '0.26' side = 0 )
      ( at = '23.4'  note = 66 force = '0.28' side = '-0.3' )
      ( at = '23.8'  note = 69 force = '0.28' side = '0.3' )
      ( at = '24.2'  note = 74 force = '0.28' side = '-0.3' )
      ( at = '24.6'  note = 78 force = '0.28' side = '0.3' )
      ( at = 25      note = 76 force = '0.26' side = '-0.3' )
      ( at = '25.4'  note = 81 force = '0.26' side = '0.3' )
      ( at = '28.1'  note = 62 force = '0.28' side = '-0.2' )
      ( at = '28.6'  note = 66 force = '0.28' side = '-0.1' )
      ( at = '29.15' note = 56 force = '0.24' side = '0.1' )
      ( at = '30.2'  note = 69 force = '0.3'  side = '0.1' )
      ( at = '30.7'  note = 74 force = '0.3'  side = '0.2' )
      ( at = 37      note = 66 force = '0.3'  side = '0.1' )
      ( at = 44      note = 66 force = '0.36' side = 0 )
      ( at = '45.6'  note = 69 force = '0.36' side = '0.1' )
      ( at = '47.2'  note = 73 force = '0.38' side = '0.2' )
      ( at = '50.4'  note = 69 force = '0.36' side = 0 )
      ( at = '53.6'  note = 76 force = '0.32' side = '0.2' )
      ( LINES OF piano_of_code( ) )
      ( at = '93.3'  note = 38 force = '0.8'  side = '-0.2' )
      ( at = '93.3'  note = 62 force = '0.6'  side = 0 )
      ( at = '93.3'  note = 69 force = '0.5'  side = '0.1' )
      ( at = '93.7'  note = 74 force = '0.5'  side = '0.2' )
      ( at = '95.4'  note = 78 force = '0.4'  side = '0.25' )
      ( at = 97      note = 76 force = '0.36' side = '0.2' )
      ( at = '98.4'  note = 74 force = '0.32' side = '0.1' )
      ( at = '100.4' note = 69 force = '0.34' side = 0 )
      ( at = '101.6' note = 74 force = '0.34' side = '0.1' )
      ( at = '103.2' note = 66 force = '0.3'  side = 0 )
      ( at = 105     note = 62 force = '0.34' side = 0 )
      ( at = 105     note = 50 force = '0.3'  side = '-0.2' ) ).
  ENDMETHOD.


  METHOD piano_of_topics.
    LOOP AT lcl_screenplay=>topics INTO DATA(topic).
      LOOP AT topic-notes INTO DATA(note).
        DATA(index) = sy-tabix - 1.
        APPEND VALUE #( at    = topic-at + '0.12' + half * index
                        note  = note
                        force = '0.36' + '0.05' * index
                        side  = '-0.1' + '0.15' * index ) TO result.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.


  METHOD piano_of_code.
    DATA(chord) = VALUE lcl_screenplay=>ty_notes( ( 74 ) ( 76 ) ( 78 ) ( 81 ) ( 86 ) ).
    LOOP AT lcl_code=>rows( ) INTO DATA(row).
      DATA(index) = sy-tabix - 1.
      APPEND VALUE #( at    = row-at + '0.35'
                      note  = chord[ index + 1 ]
                      force = COND #( WHEN row-kind = lcl_code=>kind-consequence THEN '0.44' ELSE '0.36' )
                      side  = '-0.2' + '0.1' * index ) TO result.
    ENDLOOP.
    result = VALUE #( BASE result
                      ( at = '63.52' note = 78 force = '0.32' side = '0.1' )
                      ( at = '63.74' note = 83 force = '0.32' side = '0.2' ) ).

    DATA(run) = VALUE lcl_screenplay=>ty_notes( ( 62 ) ( 69 ) ( 74 ) ( 78 )
                                                ( 69 ) ( 74 ) ( 78 ) ( 81 )
                                                ( 74 ) ( 78 ) ( 81 ) ( 86 ) ).
    LOOP AT run INTO DATA(note).
      index = sy-tabix - 1.
      APPEND VALUE #( at    = lcl_code=>run-at + '0.2' + '0.27' * index
                      note  = note
                      force = '0.17' + '0.012' * index
                      side  = COND #( WHEN index MOD 2 = 0 THEN '-0.3' ELSE '0.3' ) ) TO result.
    ENDLOOP.
  ENDMETHOD.


  METHOD booms.
    result = VALUE #(
      ( at = lcl_screenplay=>moments-leave + '0.1' level = '0.40' from = 82     till = 46     long = '2.6' )
      ( at = '93.25'                               level = '0.36' from = '73.4' till = '36.7' long = '3.4' ) ).
  ENDMETHOD.


  METHOD sweeps.
    DATA(moments) = lcl_screenplay=>moments.
    result = VALUE #(
      FOR wave IN lcl_screenplay=>waves
      ( from    = wave-at - '1.4'
        loudest = wave-at + '0.9'
        till    = wave-at + '4.2'
        level   = '0.20'
        bright  = 2600 ) ).
    result = VALUE #( BASE result
      ( from    = moments-part-from - '0.6'
        loudest = moments-part-from + 1
        till    = moments-part-from + '2.8'
        level   = '0.24'
        bright  = 1900 )
      ( from    = moments-gust - '1.6'
        loudest = moments-gust + '1.6'
        till    = moments-gust + '7.5'
        level   = '0.85'
        bright  = 900 )
      ( from    = '48.5'
        loudest = '56.8'
        till    = '59.6'
        level   = '0.28'
        bright  = 2300 )
      ( from    = moments-leave - '0.8'
        loudest = moments-leave + '0.6'
        till    = moments-leave + '4.6'
        level   = '0.55'
        bright  = 2300 )
      ( from    = moments-spool + '1.5'
        loudest = 93
        till    = 96
        level   = '0.24'
        bright  = 2300 ) ).
  ENDMETHOD.


  METHOD chimes.
    DATA(moments) = lcl_screenplay=>moments.
    result = VALUE #(
      FOR wave IN lcl_screenplay=>waves
      ( from = wave-at + '0.2' till = wave-at + '3.4' count = 150 level = '0.030' ) ).
    result = VALUE #( BASE result
      ( from = '57.4' till = '61.6' count = 170 level = '0.034' )
      ( from = moments-scouts-from till = moments-scouts-till count = 46 level = '0.022' )
      ( from = moments-tiles-from till = moments-tiles-from + '2.2' count = 40 level = '0.026' )
      ( from = moments-braid-from + '0.3' till = moments-braid-from + '3.4' count = 44 level = '0.022' )
      ( from = moments-part-from + '0.4' till = moments-part-from + '1.6' count = 30 level = '0.024' )
      ( from = moments-part-from + '2.5' till = moments-part-from + '3.5' count = 30 level = '0.024' )
      ( from = moments-stars-from till = moments-stars-till count = 90 level = '0.026' )
      ( from = moments-copy-from till = moments-copy-from + 3 count = 40 level = '0.022' )
      ( from = moments-flip till = moments-flip + '1.9' count = 26 level = '0.026' )
      ( from = lcl_screenplay=>greeting-at + '0.2' till = lcl_screenplay=>greeting-at + '3.4' count = 60 level = '0.040' ) ).
  ENDMETHOD.


  METHOD wind.
    DATA(gust) = lcl_screenplay=>moments-gust.
    result = VALUE #(
      FOR value IN VALUE lcl_curve=>ty_keys(
        ( at = 0         x = 0 )
        ( at = 3         x = '0.20' )
        ( at = 20        x = '0.15' )
        ( at = 30        x = '0.14' )
        ( at = gust - 1  x = '0.18' )
        ( at = gust + 1  x = '0.62' )
        ( at = gust + 4  x = '0.48' )
        ( at = gust + 9  x = '0.16' )
        ( at = 57        x = '0.05' )
        ( at = 67        x = '0.04' )
        ( at = 73        x = '0.16' )
        ( at = 95        x = '0.13' )
        ( at = 103       x = '0.2' )
        ( at = '108.5'   x = 0 ) )
      ( lcl_json=>numbers( VALUE #( ( value-at ) ( value-x ) ) ) ) ).
  ENDMETHOD.

ENDCLASS.


"! The whole direction of the film: numbers only, the picture is made in the
"! browser. The film is cut into sections, and one leaves to the next what it
"! has to know. ABAP itself remembers nothing.
CLASS lcl_film DEFINITION INHERITING FROM lcl_space FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_section,
        "! JSON with the lists bodies, rows and names
        content TYPE string,
        "! What the next section needs. Nobody else has to understand it.
        state   TYPE string,
      END OF ty_section.

    "! JSON: what the browser has to know once, at the start
    CLASS-METHODS header
      RETURNING
        VALUE(result) TYPE string.

    "! The ABAP text whose characters are the birds of the swarm
    CLASS-METHODS source
      RETURNING
        VALUE(result) TYPE string.

    "! @parameter number | From 0 to 13
    "! @parameter state  | From the section before, only the first one starts without
    "! @raising lcx_film | There is no such section, or the state does not belong to it
    CLASS-METHODS section
      IMPORTING
        number        TYPE i
        state         TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_section
      RAISING
        lcx_film.

  PRIVATE SECTION.
    CONSTANTS:
      "! Seconds of film per section
      seconds  TYPE i VALUE 8,
      sections TYPE i VALUE 14,
      "! From one state of the swarm to the next the camera takes four frames
      frames   TYPE i VALUE 4.

    DATA number TYPE i.
    DATA swarm TYPE REF TO lcl_swarm.
    DATA camera TYPE REF TO lcl_camera.

    DATA bodies TYPE string_table.
    DATA rows TYPE string_table.
    DATA names TYPE string_table.

    METHODS constructor
      IMPORTING
        number TYPE i
        state  TYPE string
      RAISING
        lcx_film.

    "! @parameter result | State for the next section
    METHODS shoot
      RETURNING
        VALUE(result) TYPE string.

    "! @parameter state | Number of the state after which the frames are taken
    METHODS take_frames
      IMPORTING
        state     TYPE i
        portraits TYPE lcl_camera=>ty_portraits.

    METHODS content
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS about_topic
      IMPORTING
        topic         TYPE lcl_screenplay=>ty_topic
      RETURNING
        VALUE(result) TYPE lcl_json=>ty_members.

    CLASS-METHODS about_effects
      RETURNING
        VALUE(result) TYPE lcl_json=>ty_members.

    CLASS-METHODS about_signs
      RETURNING
        VALUE(result) TYPE lcl_json=>ty_members.

    CLASS-METHODS about_places
      RETURNING
        VALUE(result) TYPE lcl_json=>ty_members.

    CLASS-METHODS times
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS span
      IMPORTING
        span          TYPE lcl_screenplay=>ty_span
      RETURNING
        VALUE(result) TYPE string.
ENDCLASS.


CLASS lcl_film IMPLEMENTATION.

  METHOD source.
    result = lcl_code=>text( ).
  ENDMETHOD.


  METHOD section.
    IF number NOT BETWEEN 0 AND sections - 1.
      RAISE EXCEPTION NEW lcx_film( ).
    ENDIF.
    TRY.
        DATA(film) = NEW lcl_film( number = number
                                   state  = state ).
        result-state = film->shoot( ).
        result-content = film->content( ).
      CATCH cx_sy_no_handler cx_sy_arithmetic_error cx_sy_conversion_error.
        " Every number was allowed, but no swarm can fly like that. No method on the way
        " declares such an error, so it arrives here as cx_sy_no_handler.
        RAISE EXCEPTION NEW lcx_film( ).
    ENDTRY.
  ENDMETHOD.


  METHOD constructor.
    super->constructor( ).
    me->number = number.
    swarm = NEW #( ).
    camera = NEW #( NEW lcl_way( ) ).

    DATA(memory) = NEW lcl_memory( ).
    IF number = 0.
      memory->learn( text = state
                     size = 0 ).
      RETURN.
    ENDIF.
    memory->learn( text = state
                   size = 1 + lcl_swarm=>memory_size( ) + lcl_camera=>memory_size( ) ).
    memory->recall( low  = CONV f( number )
                    high = CONV f( number ) ).
    swarm->load( memory ).
    camera->load( memory ).
  ENDMETHOD.


  METHOD shoot.
    DATA portraits TYPE lcl_camera=>ty_portraits.

    " A smooth curve needs one state before and two after the frames, and the
    " browser likes to have one more. The next section starts with the state
    " before its own frames, so four of them are flown twice.
    DATA(first) = number * seconds * lcl_swarm=>states.
    DATA(last) = first + seconds * lcl_swarm=>states - 1.
    IF number = sections - 1.
      last = lcl_screenplay=>duration * lcl_swarm=>states.
    ENDIF.
    DATA(memory) = NEW lcl_memory( ).
    memory->keep( CONV f( number + 1 ) ).

    DATA(state) = nmax( val1 = first - 1
                        val2 = 0 ).
    WHILE state <= last + 3.
      DATA(portrait) = swarm->portrait( ).
      APPEND portrait TO portraits.
      IF state = 0.
        APPEND portrait TO portraits.
      ENDIF.
      IF state > first + 2 OR number = 0.
        APPEND lcl_json=>list( VALUE #( FOR value IN portrait-numbers
                                        ( |{ value }| ) ) ) TO bodies.
      ENDIF.
      IF state = last.
        swarm->save( memory ).
      ENDIF.
      IF state BETWEEN first + 2 AND last + 2.
        take_frames( state     = state - 2
                     portraits = portraits ).
        DELETE portraits INDEX 1.
      ENDIF.
      swarm->fly_to_next_state( state ).
      state = state + 1.
    ENDWHILE.

    IF number < sections - 1.
      camera->save( memory ).
      result = memory->as_text( ).
    ENDIF.
  ENDMETHOD.


  METHOD take_frames.
    camera->watch( portraits ).
    DO frames TIMES.
      DATA(time) = lcl_screenplay=>second( state * frames + sy-index - 1 ).
      APPEND lcl_json=>numbers( camera->frame( time  = time
                                               share = nmax( val1 = time * lcl_swarm=>states - state
                                                             val2 = 0 ) ) ) TO rows.

      IF time = lcl_screenplay=>greeting-at.
        DATA(banner) = camera->banner( time ).
        APPEND lcl_json=>object( VALUE #(
          BASE about_topic( lcl_screenplay=>greeting )
          ( name  = `place`
            value = lcl_json=>vector( value    = banner-place
                                      decimals = 3 ) )
          ( name  = `right`
            value = lcl_json=>vector( banner-right ) )
          ( name  = `em`
            value = lcl_json=>number( value    = banner-em
                                      decimals = 4 ) ) ) ) TO names.
      ENDIF.
    ENDDO.
  ENDMETHOD.


  METHOD content.
    result = lcl_json=>object( VALUE #( ( name  = `bodies`
                                          value = lcl_json=>list( bodies ) )
                                        ( name  = `rows`
                                          value = lcl_json=>list( rows ) )
                                        ( name  = `names`
                                          value = lcl_json=>list( names ) ) ) ).
  ENDMETHOD.


  METHOD header.
    result = lcl_json=>object( VALUE #(
      ( name  = `length`
        value = |{ lcl_screenplay=>duration }| )
      ( name  = `section`
        value = |{ seconds }| )
      ( name  = `sections`
        value = |{ sections }| )
      ( name  = `states`
        value = |{ lcl_swarm=>states }| )
      ( name  = `ticks`
        value = |{ lcl_screenplay=>ticks }| )
      ( name  = `row`
        value = lcl_json=>list( VALUE #( FOR name IN lcl_camera=>names( )
                                         ( lcl_json=>text( name ) ) ) ) )
      ( name  = `topics`
        value = lcl_json=>list( VALUE #( FOR topic IN lcl_screenplay=>topics
                                         ( lcl_json=>object( about_topic( topic ) ) ) ) ) )
      ( name  = `greeting`
        value = lcl_json=>object( about_topic( lcl_screenplay=>greeting ) ) )
      ( name  = `code`
        value = lcl_code=>directions( ) )
      ( name  = `times`
        value = times( ) )
      ( name  = `music`
        value = lcl_music=>score( ) )
      ( LINES OF about_effects( ) )
      ( LINES OF about_signs( ) )
      ( LINES OF about_places( ) ) ) ).
  ENDMETHOD.


  METHOD about_topic.
    result = VALUE #( ( name  = `at`
                        value = lcl_json=>number( topic-at ) )
                      ( name  = `name`
                        value = lcl_json=>text( topic-name ) )
                      ( name  = `effect`
                        value = lcl_json=>text( topic-effect ) ) ).
  ENDMETHOD.


  METHOD about_effects.
    DATA(moments) = lcl_screenplay=>moments.
    result = VALUE #(
      ( name  = `waves`
        value = lcl_json=>list( VALUE #(
          FOR wave IN lcl_screenplay=>waves
          ( lcl_json=>object( VALUE #( ( name  = `at`
                                         value = lcl_json=>number( wave-at ) )
                                       ( name  = `from`
                                         value = lcl_json=>vector( wave-from ) )
                                       ( name  = `speed`
                                         value = lcl_json=>number( wave-speed ) )
                                       ( name  = `power`
                                         value = lcl_json=>number( wave-power ) ) ) ) ) ) ) )
      ( name  = `scouts`
        value = lcl_json=>object( VALUE #( ( name  = `at`
                                             value = lcl_json=>number( moments-scouts-from ) )
                                           ( name  = `long`
                                             value = lcl_json=>number( moments-scouts-till - moments-scouts-from ) ) ) ) )
      ( name  = `guard`
        value = span( moments-guard ) )
      ( name  = `part`
        value = lcl_json=>object( VALUE #( ( name  = `from`
                                             value = lcl_json=>number( moments-part-from ) )
                                           ( name  = `till`
                                             value = lcl_json=>number( moments-part-till ) )
                                           ( name  = `wide`
                                             value = `25` ) ) ) )
      ( name  = `braid`
        value = span( moments-braid ) )
      ( name  = `steps`
        value = span( moments-steps ) )
      ( name  = `tiles`
        value = span( moments-tiles ) )
      ( name  = `gust`
        value = lcl_json=>object( VALUE #( ( name  = `at`
                                             value = lcl_json=>number( moments-gust ) )
                                           ( name  = `speed`
                                             value = `48` ) ) ) )
      ( name  = `lane`
        value = lcl_json=>object( VALUE #( ( name  = `at`
                                             value = lcl_json=>number( moments-gust + half ) )
                                           ( name  = `speed`
                                             value = `48` )
                                           ( name  = `wide`
                                             value = `9` ) ) ) )
      ( name  = `copy`
        value = span( moments-copy ) )
      ( name  = `stars`
        value = lcl_json=>object( VALUE #( ( name  = `at`
                                             value = lcl_json=>number( moments-stars-from ) )
                                           ( name  = `long`
                                             value = lcl_json=>number( moments-stars-till - moments-stars-from ) ) ) ) ) ).
  ENDMETHOD.


  METHOD about_signs.
    DATA(way) = NEW lcl_way( ).
    result = VALUE #(
      ( name  = `marks`
        value = lcl_json=>list( VALUE #(
          FOR sign IN way->signs( )
          ( lcl_json=>object( VALUE #(
              ( name  = `name`
                value = lcl_json=>text( sign-topic-name ) )
              ( name  = `x`
                value = lcl_json=>number( value    = sign-x
                                          decimals = 3 ) )
              ( name  = `z`
                value = lcl_json=>number( value    = sign-z
                                          decimals = 3 ) )
              ( name  = `lit`
                value = lcl_json=>number( sign-topic-at + 3 ) )
              ( name  = `before`
                value = lcl_json=>text( sign-topic-formerly ) )
              ( name  = `flip`
                value = COND #( WHEN sign-topic-formerly IS INITIAL
                                THEN `0`
                                ELSE lcl_json=>number( lcl_screenplay=>moments-flip ) ) ) ) ) ) ) ) )
      ( name  = `em`
        value = `3.9` )
      ( name  = `posts`
        value = lcl_json=>list( VALUE #(
          FOR post IN way->posts( )
          ( lcl_json=>numbers( values   = VALUE #( ( post-x ) ( post-z ) ( post-height ) )
                               decimals = 2 ) ) ) ) ) ).
  ENDMETHOD.


  METHOD about_places.
    DATA(number) = NEW lcl_number( ).
    result = VALUE #(
      ( name  = `grid`
        value = lcl_json=>object( VALUE #( ( name  = `nx`
                                             value = |{ lcl_swarm=>grid-nx }| )
                                           ( name  = `ny`
                                             value = |{ lcl_swarm=>grid-ny }| )
                                           ( name  = `nz`
                                             value = |{ lcl_swarm=>grid-nz }| )
                                           ( name  = `cell`
                                             value = lcl_json=>number( lcl_swarm=>grid-cell ) ) ) ) )
      ( name  = `heart`
        value = lcl_json=>vector( lcl_swarm=>heart ) )
      ( name  = `page`
        value = lcl_json=>list( VALUE #( ( lcl_json=>vector( value    = lcl_camera=>page-right
                                                             decimals = 9 ) )
                                         ( lcl_json=>vector( value    = lcl_camera=>page-up
                                                             decimals = 9 ) )
                                         ( lcl_json=>vector( value    = lcl_camera=>page-out
                                                             decimals = 9 ) ) ) ) )
      ( name  = `path`
        value = lcl_json=>object( VALUE #(
          ( name  = `seconds`
            value = lcl_json=>number( value    = number->seconds
                                      decimals = 4 ) )
          ( name  = `points`
            value = lcl_json=>list( VALUE #(
              FOR point IN number->points
              ( lcl_json=>numbers( values   = VALUE #( ( point-place-x ) ( point-place-y ) ( point-place-z ) ( point-ink ) )
                                   decimals = 3 ) ) ) ) ) ) ) )
      ( name  = `horizon`
        value = lcl_json=>vector( lcl_number=>horizon ) ) ).
  ENDMETHOD.


  METHOD times.
    DATA(moments) = lcl_screenplay=>moments.
    result = lcl_json=>object( VALUE #( ( name  = `dive`
                                          value = lcl_json=>number( moments-dive ) )
                                        ( name  = `inside`
                                          value = lcl_json=>number( moments-inside ) )
                                        ( name  = `land`
                                          value = lcl_json=>number( moments-land ) )
                                        ( name  = `read`
                                          value = lcl_json=>number( moments-read ) )
                                        ( name  = `row`
                                          value = `0.48` )
                                        ( name  = `leave`
                                          value = lcl_json=>number( moments-leave ) )
                                        ( name  = `wide`
                                          value = lcl_json=>number( moments-wide ) )
                                        ( name  = `spool`
                                          value = lcl_json=>number( moments-spool ) ) ) ).
  ENDMETHOD.


  METHOD span.
    result = lcl_json=>object( VALUE #( ( name  = `from`
                                          value = lcl_json=>number( span-from ) )
                                        ( name  = `till`
                                          value = lcl_json=>number( span-till ) ) ) ).
  ENDMETHOD.

ENDCLASS.


"! The empty page. Everything on it is drawn by the script of lcl_browser.
CLASS lcl_page DEFINITION FINAL CREATE PRIVATE.

  PUBLIC SECTION.
    "! What every answer of the service has in common
    CLASS-METHODS headers
      RETURNING
        VALUE(result) TYPE if_web_http_request=>name_value_pairs.

    "! @parameter client | Digits only: the client from the address, if it has one
    CLASS-METHODS document
      IMPORTING
        client        TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS style
      RETURNING
        VALUE(result) TYPE string.
ENDCLASS.


CLASS lcl_page IMPLEMENTATION.

  METHOD headers.
    " The page needs nothing but this service, so nothing else is allowed
    DATA(policy) = `default-src 'none'; script-src 'self'; style-src 'self'; connect-src 'self'; img-src data:; `
                && `base-uri 'none'; form-action 'none'; frame-ancestors 'self'`.
    result = VALUE #( ( name  = `content-security-policy`
                        value = policy )
                      ( name  = `cache-control`
                        value = `no-store` )
                      ( name  = `x-content-type-options`
                        value = `nosniff` )
                      ( name  = `referrer-policy`
                        value = `no-referrer` ) ).
  ENDMETHOD.

  METHOD document.
    DATA(what_we_see) = `A swarm of lights over a tidal flat at dusk goes through the year 2026 of the ABAP world. `
                     && `Every light is a character of ABAP code. At the end the swarm flies the number 2027 `
                     && `and leaves for the horizon.`.
    DATA(address) = COND string( WHEN client IS INITIAL
                                 THEN `?part=`
                                 ELSE |?sap-client={ client }&amp;part=| ).
    DATA(rows) = VALUE string_table(
      ( `<!doctype html>` )
      ( `<html lang="en">` )
      ( `<head>` )
      ( `<meta charset="utf-8">` )
      ( `<meta name="viewport" content="width=device-width,initial-scale=1">` )
      ( `<title>2027</title>` )
      ( `<link rel="icon" href="data:,">` )
      ( |<link rel="stylesheet" href="{ address }style">| )
      ( |<script src="{ address }script" defer></script>| )
      ( `</head>` )
      ( `<body>` )
      ( |<canvas id="film" role="img" aria-label="{ what_we_see }"></canvas>| )
      ( `<button id="start" type="button"><span id="hint">ABAP is computing the swarm</span></button>` )
      ( `<p id="note" role="status"></p>` )
      ( `<noscript>This film needs JavaScript</noscript>` )
      ( `</body>` )
      ( `</html>` ) ).
    result = concat_lines_of( table = rows
                              sep   = |\n| ).
  ENDMETHOD.

  METHOD style.
    DATA(rows) = VALUE string_table(
      ( `html, body { margin: 0; height: 100%; background: #000; overflow: hidden }` )
      ( `body { display: grid; place-items: center; cursor: default; color: #e9e2d6;` )
      ( `  font: 400 14px/1.6 ui-monospace, "SF Mono", Menlo, Consolas, "DejaVu Sans Mono", monospace;` )
      ( `  letter-spacing: .06em; text-shadow: 0 0 18px #000 }` )
      ( `.playing { cursor: none }` )
      ( `canvas, noscript { grid-area: 1 / 1 }` )
      ( `canvas { display: block; opacity: 0; transition: opacity 1.6s }` )
      ( `canvas.on { opacity: 1 }` )
      ( `canvas.old { animation: leave 2.4s ease-in-out both }` )
      ( `@keyframes leave { from { opacity: 1 } to { opacity: 0 } }` )
      ( `#start { position: fixed; inset: 0; width: 100%; padding: 0 0 15vh; display: grid; place-items: end center;` )
      ( `  border: 0; background: none; color: inherit; font: inherit; letter-spacing: inherit; text-shadow: inherit;` )
      ( `  cursor: pointer; transition: opacity 1.2s, visibility 1.2s }` )
      ( `#start.off { opacity: 0; visibility: hidden; pointer-events: none }` )
      ( `#start:focus { outline: none }` )
      ( `#start:focus-visible span { outline: 1px solid #e9e2d6; outline-offset: 12px }` )
      ( `#hint { opacity: .85 }` )
      ( `#hint small { display: block; font-size: 11px; opacity: .55; text-align: center; margin-top: .4em }` )
      ( `#note { position: fixed; bottom: 15vh; margin: 0; opacity: 0; visibility: hidden;` )
      ( `  transition: opacity .8s, visibility .8s }` )
      ( `.waiting canvas.on { opacity: .4 }` )
      ( `.waiting #note { opacity: .85; visibility: visible }` ) ).
    result = concat_lines_of( table = rows
                              sep   = |\n| ).
  ENDMETHOD.

ENDCLASS.


"! The programs for the graphics card, written in GLSL. Every effect in the table of topics that changes the
"! flight has its own method here, named like the effect.
CLASS lcl_shaders DEFINITION FINAL CREATE PRIVATE.

  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_shader,
        name TYPE string,
        code TYPE string_table,
      END OF ty_shader,
      ty_shaders TYPE STANDARD TABLE OF ty_shader WITH EMPTY KEY.

    CLASS-METHODS all
      RETURNING
        VALUE(result) TYPE ty_shaders.

  PRIVATE SECTION.
    "! Every program begins with this
    CLASS-METHODS head
      RETURNING
        VALUE(result) TYPE string_table.

    "! What the flight program gets from the browser and hands on to the camera
    CLASS-METHODS flight_inputs
      RETURNING
        VALUE(result) TYPE string_table.

    "! The body from ABAP has 250 nodes. Here every light finds its own place between them
    CLASS-METHODS flight_body
      RETURNING
        VALUE(result) TYPE string_table.

    "! Small troops go ahead on their own, make a round and come back
    CLASS-METHODS scouting
      RETURNING
        VALUE(result) TYPE string_table.

    "! Everybody stays close
    CLASS-METHODS guarding
      RETURNING
        VALUE(result) TYPE string_table.

    "! True or false: the swarm parts into two halves. First one side shines, then the other
    CLASS-METHODS parting
      RETURNING
        VALUE(result) TYPE string_table.

    "! Two strands, wound around each other: everybody belongs to one of them
    CLASS-METHODS braiding
      RETURNING
        VALUE(result) TYPE string_table.

    "! The work is done in four steps. The third one fails: it starts again there, not at the first
    CLASS-METHODS stepping
      RETURNING
        VALUE(result) TYPE string_table.

    "! A whole screen: the swarm stands in tiles, and one after the other switches on
    CLASS-METHODS tiling
      RETURNING
        VALUE(result) TYPE string_table.

    "! One in four joins the copy: the same swarm once more, smaller, on its own way
    CLASS-METHODS cloning
      RETURNING
        VALUE(result) TYPE string_table.

    "! The wind blows a lane into the swarm, makes it flutter and tears a few birds out of it
    CLASS-METHODS breeze
      RETURNING
        VALUE(result) TYPE string_table.

    "! Whoever has a line in the text lands there, everybody else makes room
    CLASS-METHODS landing
      RETURNING
        VALUE(result) TYPE string_table.

    "! The way of 2027: one after the other they leave the cloud and fly the same line
    CLASS-METHODS migration
      RETURNING
        VALUE(result) TYPE string_table.

    "! How bright a bird is: its wings, the waves of light, the page and the train
    CLASS-METHODS flight_light
      RETURNING
        VALUE(result) TYPE string_table.

    "! Where is every light, now and one shutter time earlier? One topic after the other
    CLASS-METHODS flight_main
      RETURNING
        VALUE(result) TYPE string_table.

    "! The greeting at the shore, what flies in the wind, and the stars
    CLASS-METHODS signs
      RETURNING
        VALUE(result) TYPE string_table.

    "! Shared by everything that is seen through the lens
    CLASS-METHODS camera
      RETURNING
        VALUE(result) TYPE string_table.

    "! From afar and out of focus: a point of light, drawn out by its movement
    CLASS-METHODS dot_vertex
      RETURNING
        VALUE(result) TYPE string_table.

    "! A soft spot, or a pale disc when it is out of focus
    CLASS-METHODS dot_fragment
      RETURNING
        VALUE(result) TYPE string_table.

    "! Names and posts beside the way. They have no light of their own, so they mostly cover
    CLASS-METHODS marks_vertex
      RETURNING
        VALUE(result) TYPE string_table.

    "! Letters from the strip of names, or a plain post
    CLASS-METHODS marks_fragment
      RETURNING
        VALUE(result) TYPE string_table.

    "! Close and in focus: the character itself
    CLASS-METHODS glyph_vertex
      RETURNING
        VALUE(result) TYPE string_table.

    "! One field of the picture with all characters, as sharp as the lens allows
    CLASS-METHODS glyph_fragment
      RETURNING
        VALUE(result) TYPE string_table.

    "! One triangle that covers the whole picture
    CLASS-METHODS full_vertex
      RETURNING
        VALUE(result) TYPE string_table.

    "! The air around the lights, first step: half the size
    CLASS-METHODS shrink_fragment
      RETURNING
        VALUE(result) TYPE string_table.

    "! The air around the lights, second step: back to the full size, softly
    CLASS-METHODS grow_fragment
      RETURNING
        VALUE(result) TYPE string_table.

    "! The evening over the tidal flat: sky, far bank, and what the picture needs for them
    CLASS-METHODS evening
      RETURNING
        VALUE(result) TYPE string_table.

    "! The flat: water, sand banks, gusts, and the reflection of the swarm
    CLASS-METHODS water
      RETURNING
        VALUE(result) TYPE string_table.

    "! Puts evening, water, haze and lights together and develops the film
    CLASS-METHODS picture_main
      RETURNING
        VALUE(result) TYPE string_table.
ENDCLASS.


CLASS lcl_shaders IMPLEMENTATION.

  METHOD all.
    result = VALUE #(
      ( name = `head`
        code = head( ) )
      ( name = `nothing`
        code = VALUE #( ( `out vec4 o; void main() { o = vec4(0.); }` ) ) )
      ( name = `flight`
        code = VALUE #( ( LINES OF flight_inputs( ) )
                         ( LINES OF flight_body( ) )
                         ( LINES OF scouting( ) )
                         ( LINES OF guarding( ) )
                         ( LINES OF parting( ) )
                         ( LINES OF braiding( ) )
                         ( LINES OF stepping( ) )
                         ( LINES OF tiling( ) )
                         ( LINES OF cloning( ) )
                         ( LINES OF breeze( ) )
                         ( LINES OF landing( ) )
                         ( LINES OF migration( ) )
                         ( LINES OF flight_light( ) )
                         ( LINES OF flight_main( ) ) ) )
      ( name = `signs`
        code = signs( ) )
      ( name = `dot_vertex`
        code = VALUE #( ( LINES OF camera( ) )
                         ( LINES OF dot_vertex( ) ) ) )
      ( name = `dot_fragment`
        code = dot_fragment( ) )
      ( name = `glyph_vertex`
        code = VALUE #( ( LINES OF camera( ) )
                         ( LINES OF glyph_vertex( ) ) ) )
      ( name = `glyph_fragment`
        code = glyph_fragment( ) )
      ( name = `marks_vertex`
        code = VALUE #( ( LINES OF camera( ) )
                         ( LINES OF marks_vertex( ) ) ) )
      ( name = `marks_fragment`
        code = marks_fragment( ) )
      ( name = `full_vertex`
        code = full_vertex( ) )
      ( name = `shrink_fragment`
        code = shrink_fragment( ) )
      ( name = `grow_fragment`
        code = grow_fragment( ) )
      ( name = `picture`
        code = VALUE #( ( LINES OF evening( ) )
                         ( LINES OF water( ) )
                         ( LINES OF picture_main( ) ) ) ) ).
  ENDMETHOD.

  METHOD head.
    result = VALUE #(
      ( `precision highp float;` )
      ( `precision highp int;` )
      ( `precision highp sampler2D;` )
      ( `precision highp sampler3D;` )
      ( `float soft(float from, float till, float x) {` )
      ( `  float k = clamp((x - from) / (till - from), 0., 1.);` )
      ( `  return k*k*k*(k*(k*6. - 15.) + 10.);` )
      ( `}` )
      ( `// Chance without a table: every place has two numbers between 0 and 1 in every series. Two halves take` )
      ( `// turns, each is stirred with what has become of the other. Whole numbers, so all cards agree.` )
      ( `vec2 chance(uvec2 place, uint series) {` )
      ( `  const uint PI = 3141592653u;` )
      ( `  uint left = place.x + series*2027u, right = place.y + series*109u;` )
      ( `  for (uint k = 0u; k < 5u; k++) {` )
      ( `    uint stirred = left ^ ((right + 1u + k*31u) * PI >> 11);` )
      ( `    left = right;` )
      ( `    right = stirred;` )
      ( `  }` )
      ( `  return vec2(left, right) / 2097152.;` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD flight_inputs.
    result = VALUE #(
      ( `layout(location=0) in vec4 aBody;   // place in the resting body, dice` )
      ( `layout(location=1) in vec4 aSlot;   // place on the page, when it lands (-1: never)` )
      ( `layout(location=2) in vec4 aTrain;  // place in the train: seconds behind the first, line, across, deep` )
      ( `layout(location=3) in uvec4 aKind;  // character, colour, loudness, dice` )
      ( `out vec4 oNow;` )
      ( `out vec4 oThen;` )
      ( `` )
      ( `uniform sampler3D uBody0, uBody1, uBank;` )
      ( `uniform sampler2D uPath;            // way of the train: x, y, z, how much it belongs to the number` )
      ( `uniform float uPathSeconds, uTrain[2];` )
      ( `uniform float uTau[2], uFilm[2], uRoom[2], uDim, uGust;` )
      ( `uniform vec3 uMiddle[2], uHeart[2], uEye, uHeartPlace;` )
      ( `uniform vec3 uUp, uAside;           // up and right in the picture` )
      ( `uniform mat3 uPage;` )
      ( `` )
      ( `// the topics: when they begin and end` )
      ( `uniform vec4 uWave[WAVES];          // where the light enters the body, when` )
      ( `uniform vec2 uForce[WAVES];         // speed, power` )
      ( `uniform vec2 uScouts;               // when, how long` )
      ( `uniform vec2 uGuard, uSteps, uTiles, uCopy, uBraid;` )
      ( `uniform vec3 uPart;                 // from, till, half the gap` )
      ( `uniform vec3 uLane;                 // when, speed, half width` )
      ( `` )
      ( `// the page: when it lands, for how long, when it leaves` )
      ( `uniform vec3 uLand;` )
      ( `uniform vec4 uRow[ROWS];            // height, when, true or false, where the name ends` )
      ( `uniform vec4 uCut[CUTS];            // pieces that fly away: height, from, till, when` )
      ( `uniform vec4 uRun;                  // light runs down the rule: top, bottom, when, seconds per metre` )
      ( `` )
      ( `const vec2 TILE = vec2(11., 8.);    // metres` )
      ( `` )
      ( `// what the topics do to the light of one bird` )
      ( `vec3 dice;` )
      ( `float sent, work, met, truth, screen;` )
      ( `// how far it has landed on the page or joined the train` )
      ( `float landed, gone, flown, ink;` )
      ( `bool written;` ) ).
  ENDMETHOD.

  METHOD flight_body.
    result = VALUE #(
      ( `// smooth cubic lookup in the coarse body, eight reads` )
      ( `vec3 body(sampler3D s, vec3 q) {` )
      ( `  vec3 p = q / CELL + .5 * (GRID - 1.), i = floor(p), f = p - i, g = 1. - f;` )
      ( `  vec3 w0 = g*g*g / 6., w1 = (3.*f*f*f - 6.*f*f + 4.) / 6., w3 = f*f*f / 6., w2 = 1. - w0 - w1 - w3;` )
      ( `  vec3 a = w0 + w1, b = w2 + w3;` )
      ( `  vec3 u = (i - .5 + w1 / a) / GRID, v = (i + 1.5 + w3 / b) / GRID;` )
      ( `  vec3 front = a.y * (a.x * texture(s, u).xyz + b.x * texture(s, vec3(v.x, u.yz)).xyz)` )
      ( `             + b.y * (a.x * texture(s, vec3(u.x, v.y, u.z)).xyz + b.x * texture(s, vec3(v.xy, u.z)).xyz);` )
      ( `  vec3 back  = a.y * (a.x * texture(s, vec3(u.xy, v.z)).xyz + b.x * texture(s, vec3(v.x, u.y, v.z)).xyz)` )
      ( `             + b.y * (a.x * texture(s, vec3(u.x, v.yz)).xyz + b.x * texture(s, v).xyz);` )
      ( `  return a.z * front + b.z * back;` )
      ( `}` )
      ( `` )
      ( `// Birds are not sewn to their neighbours: everyone wanders through the swarm ...` )
      ( `vec3 wander(vec3 q, float t) {` )
      ( `  vec3 w = .16 + .22*dice;` )
      ( `  return q + vec3(5.2, 3., 4.) * (sin(t*w + 6.283*dice.yzx) - sin(6.283*dice.yzx)) * smoothstep(0., 6., t);` )
      ( `}` )
      ( `` )
      ( `// ... and small neighbourhoods sway together: waves of density, then everyone's own hurry` )
      ( `vec3 restless(vec3 q, float t) {` )
      ( `  vec3 a = vec3(0.);` )
      ( `  q += 6. * sin(q.yzx * .083 + vec3(0., 2., 4.) + .21*t) + 2.5 * sin(q.zxy * .21 + vec3(1., 5., 3.) - .3*t);` )
      ( `  a += vec3(1.9, .5, .5) * sin(dot(q, vec3(.17, .07, .05)) - 1.3*t);` )
      ( `  a += vec3(.4, 1.5, .6) * sin(dot(q, vec3(.09, .27, -.12)) + 1.1*t + 1.3);` )
      ( `  a += vec3(-.4, .6, 1.1) * sin(dot(q, vec3(-.21, .17, .41)) + 1.7*t + 4.1);` )
      ( `  a += vec3(.55, -.35, .2) * sin(dot(q, vec3(.71, -.38, .22)) - 2.6*t + 2.2);` )
      ( `  a += .75 * sin(t * (.9 + 1.5*dice.zxy) + 6.283*dice + q.yzx*.9);` )
      ( `  a += .22 * sin(t * (2.6 + 2.2*dice.yzx) + 12.5*dice);` )
      ( `  return a;` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD scouting.
    result = VALUE #(
      ( `vec3 scouting(vec3 x, vec3 middle, float film) {` )
      ( `  sent = 0.;` )
      ( `  float go = film - uScouts.x;` )
      ( `  if (go <= 0. || go >= uScouts.y + 1. || dice.z >= .085) return x;` )
      ( `  float troop = floor(dice.y*5.);` )
      ( `  float u = clamp((go - .12*troop - .3*dice.x) / (uScouts.y - .6), 0., 1.);` )
      ( `  float a = 1.2566*troop + .5 + 1.9*u;` )
      ( `  sent = soft(0., .34, u) * (1. - soft(.66, 1., u));` )
      ( `  vec3 round_ = vec3((59. + 3.*troop)*cos(a), 17.*sin(a) - 1., 10.*sin(a*1.3 + troop));` )
      ( `  vec3 own = (fract(aBody.w * vec3(211., 389., 613.)) - .5) * vec3(12., 5., 9.);` )
      ( `  return mix(x, middle + round_ + own + .8*sin(film*(1.5 + 2.*dice.zxy) + 6.283*dice), sent);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD guarding.
    result = VALUE #(
      ( `vec3 guarding(vec3 x, vec3 middle, float film) {` )
      ( `  met = soft(uGuard.x, uGuard.x + 1.7, film - .3*dice.x) * (1. - soft(uGuard.y - 1.2, uGuard.y + .5, film));` )
      ( `  return middle + (x - middle) * mix(vec3(1.), vec3(.50, .86, .7), met);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD parting.
    result = VALUE #(
      ( `vec3 parting(vec3 x, vec3 middle, float film) {` )
      ( `  float split = soft(uPart.x, uPart.x + 1.4, film - .5*dice.x);` )
      ( `  split *= 1. - soft(uPart.y - 1.7, uPart.y + .4, film - .6*dice.y);` )
      ( `  if (split <= 0.) return x;` )
      ( `  vec3 rel = x - middle;` )
      ( `  float side = dot(rel, uAside), high = dot(rel, uUp);` )
      ( `  float ragged = .10*sin(high*.23 + 1.7) + .07*sin(high*.61 + sign(side)*2. + film*.7) + .16*(dice.x - .5);` )
      ( `  float gap = uPart.z * split * (1. + ragged);` )
      ( `  float turn = soft(-.3, .3, film - .5*(uPart.x + uPart.y) - .25*dice.x);` )
      ( `  truth *= mix(1., mix(.30, 1.55, side < 0. ? turn : 1. - turn), split);` )
      ( `  return x + uAside * ((side < 0. ? -1. : 1.) * sqrt(side*side + gap*gap) - side);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD braiding.
    result = VALUE #(
      ( `vec3 braiding(vec3 x, vec3 middle, float film) {` )
      ( `  truth = 1.;` )
      ( `  float wound = soft(uBraid.x, uBraid.x + 1.5, film - .7*dice.x);` )
      ( `  wound *= 1. - soft(uBraid.y - 1.6, uBraid.y + .3, film - .6*dice.y);` )
      ( `  if (wound <= 0.) return x;` )
      ( `  vec3 rel = x - middle, deep = cross(uAside, uUp);` )
      ( `  float s = dot(rel, uAside), h = dot(rel, uUp), d = dot(rel, deep);` )
      ( `  float strand = dice.y < .5 ? 1. : -1., turn = s*.083 - 1.25*(film - uBraid.x);` )
      ( `  float R = 12.5 * (1. + .12*sin(s*.19 + film)) * (1. - .35*smoothstep(30., 60., abs(s)));` )
      ( `  truth = mix(1., (strand > 0. ? 1.45 : .95) * (1. + .45*cos(turn)*strand), wound);` )
      ( `  return x + (uUp * (strand*R*sin(turn) + .36*h - h) + deep * (strand*R*cos(turn) + .42*d - d)) * wound;` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD stepping.
    result = VALUE #(
      ( `vec3 stepping(vec3 x, vec3 middle, float film) {` )
      ( `  work = 1.;` )
      ( `  float clock = film - uSteps.x - .3*dice.x;` )
      ( `  if (clock <= 0. || film >= uSteps.y + 1.2) return x;` )
      ( `  float line = clamp(floor(aBody.y / 6.5), -2., 1.), no = 1. - line;` )
      ( `  bool third = no == 2.;` )
      ( `  float from = no < 2. ? .5*no : no < 3. ? 1. : 2.6, again = third ? 2.1 : from;` )
      ( `  float fails = third ? soft(1.65, 2.0, clock) * (1. - soft(2.1, 2.5, clock)) : 0.;` )
      ( `  float over = soft(uSteps.y - 1.6, uSteps.y + .4, film - .5*dice.y);` )
      ( `  float step_ = third` )
      ( `    ? max(soft(1., 1.7, clock) * (1. - soft(1.65, 2.0, clock)), soft(2.1, 2.9, clock))` )
      ( `    : soft(from, from + .9, clock);` )
      ( `  step_ *= 1. - over;` )
      ( `  // a step that is done lights up once` )
      ( `  float done = clock - again - .55, flash = 1.5*soft(-.1, .1, done) * exp(-max(done, 0.)*2.6);` )
      ( `  work = mix(1., (.62 + .38*step_) * (1. - .75*fails) + flash, 1. - over);` )
      ( `  vec3 rel = x - middle;` )
      ( `  float bow = 1.8*sin(dot(rel, vec3(.045, 0., .03)) + film*.8);` )
      ( `  float up = (line * 8.2 + 4.1 + bow - dot(rel, uUp)) * .90 * step_;` )
      ( `  return x + uUp * up - uUp * fails * (2. + 7.*dice.y);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD tiling.
    result = VALUE #(
      ( `vec3 tiling(vec3 x, vec3 middle, float film) {` )
      ( `  screen = 1.;` )
      ( `  float tiled = soft(uTiles.x, uTiles.x + .9, film) * (1. - soft(uTiles.y - .9, uTiles.y + .7, film));` )
      ( `  if (tiled <= 0.) return x;` )
      ( `  vec3 rel = x - middle;` )
      ( `  vec2 g = vec2(dot(rel, uAside), dot(rel, uUp)) / TILE, e = (fract(g) - .5) * TILE;` )
      ( `  // nobody shines at the edge, there they change places` )
      ( `  vec2 tile = floor(g), a = abs(fract(g) - .5);` )
      ( `  float turn = .09*(tile.x + 6.) + .8*chance(uvec2(ivec2(tile) + 64), 10u).x;` )
      ( `  float on = film - uTiles.x - .55 - turn, edge = smoothstep(.42, .48, max(a.x, a.y));` )
      ( `  screen = mix(1., (1. - edge) * (.16 + soft(0., .12, on) * (1.35 + 2.4*exp(-max(on, 0.)*3.))), tiled);` )
      ( `  return x - (uAside * e.x + uUp * e.y) * .30 * tiled;` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD cloning.
    result = VALUE #(
      ( `vec3 cloning(vec3 x, vec3 middle, float film) {` )
      ( `  float apart = soft(uCopy.x, uCopy.x + 2.2, film - .7*dice.x);` )
      ( `  apart *= 1. - soft(uCopy.y - 2.2, uCopy.y, film - .5*dice.y);` )
      ( `  if (apart <= 0. || dice.z <= .74) return x;` )
      ( `  vec3 away = uAside * 76. + uUp * (4.*sin(3.1416*apart) - 5.);` )
      ( `  return middle + (x - middle) * mix(1., .46, apart) + away * apart;` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD breeze.
    result = VALUE #(
      ( `vec3 breeze(vec3 x, vec3 q, vec3 middle, float film) {` )
      ( `  float gale = film - uLane.x;` )
      ( `  if (gale > 0. && gale < 10.) {       // the lane comes from the right` )
      ( `    vec3 rel = x - middle;` )
      ( `    float past = gale - (52. - rel.x) / uLane.y;` )
      ( `    float rag = 1. + .22*sin(rel.x*.17 + film*1.3) + .16*sin(rel.x*.43 - film*2.1) + .30*(dice.x - .5);` )
      ( `    float open = soft(0., 1.1, past) * (1. - soft(3.1 + .8*dice.z, 5.7 + 1.2*dice.y, past));` )
      ( `    float R = uLane.z * open * rag * (1. - smoothstep(26., 62., -rel.x)), b = rel.y + .10*rel.x;` )
      ( `    x.y += (b < 0. ? -1. : 1.) * sqrt(b*b + R*R) - b;` )
      ( `  }` )
      ( `  float high = clamp((x.y - middle.y) / 18., -1., 1.2);` )
      ( `  x += uGust * vec3(-4.*high - 1.6*sin(x.x*.16 + film*9.),` )
      ( `                    1.5*(1. + .5*high)*sin(x.x*.13 + x.z*.05 + film*8.5),` )
      ( `                    1.2*sin(x.x*.11 + film*7.));` )
      ( `  float torn = smoothstep(.52, 1., dice.x + .10*sin(q.x*.13 + film*1.7) + .10*sin(q.y*.31 - film*2.3));` )
      ( `  float far = (8. + 58.*dice.y*dice.y) * (.75 + .25*sin(film*1.3 + 6.3*dice.z));` )
      ( `  return x + vec3(-1., -.13, .1) * uGust * torn * far;` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD landing.
    result = VALUE #(
      ( `vec3 landing(vec3 x, vec3 heart, float room, float film) {` )
      ( `  landed = 0.;` )
      ( `  if (aSlot.w < 0.) {` )
      ( `    vec3 ahead = uPage * vec3(0., 0., 1.), rel = x - heart;` )
      ( `    return x - ahead * room * exp(-dot(rel, rel) / 500.) * max(0., dot(rel, ahead) + 5.);` )
      ( `  }` )
      ( `  float off = uLand.z + .045*length(aSlot.xyz - vec3(.3, -3., 0.)) + .25*dice.x, closer = 0.;` )
      ( `  gone = 0.;` )
      ( `  if (written) for (int c = 0; c < CUTS; c++) {` )
      ( `    if (abs(aSlot.y - uCut[c].x) >= .1) continue;` )
      ( `    float age = film - uCut[c].w;      // the wrapping flies away, the rest closes up` )
      ( `    if (aSlot.x > uCut[c].z) {` )
      ( `      closer += (uCut[c].z - uCut[c].y) * soft(.18, .75, age - .012*(aSlot.x - uCut[c].z));` )
      ( `    } else if (aSlot.x > uCut[c].y) {` )
      ( `      off = uCut[c].w + .10*dice.x;` )
      ( `      gone = soft(0., .9, age - .10*dice.x);` )
      ( `    }` )
      ( `  }` )
      ( `  landed = soft(0., 1., (film - uLand.x - uLand.y*aSlot.w) / (1.5 + 1.1*dice.y));` )
      ( `  landed *= 1. - soft(0., 1., (film - off) / 1.25);` )
      ( `  float a = film*.55, bend = .16*sin(aSlot.x*.42 + a) + .10*sin(aSlot.x*.23 - aSlot.y*.5 + a*1.3);` )
      ( `  float shiver = .30*exp(-pow((film - uLand.z + 1.6 - .11*(aSlot.x + 14.)) / .16, 2.));` )
      ( `  vec3 slot = aSlot.xyz + vec3(0., .02*sin(aSlot.x*.8 + a*2.), bend + shiver);` )
      ( `  // the rule at work: the text becomes a small swarm, neighbours move together` )
      ( `  float life = soft(uRun.z + .4, uLand.z + .5, film);` )
      ( `  life *= 1. - smoothstep(5., 9., length(aSlot.xy - vec2(.3, -3.)));` )
      ( `  slot += life * vec3(.10*sin(aSlot.y*2.1 - film*2.3 + aSlot.x*.5),` )
      ( `                      .13*sin(aSlot.x*1.15 - film*2.9 + aSlot.y*.7),` )
      ( `                      .42*sin(aSlot.x*.8 - film*2.4 + aSlot.y*1.1));` )
      ( `  slot.x -= closer;` )
      ( `  slot += gone * vec3(.5*(dice.x - .3), .9 + .9*dice.y, 1.6 + 1.6*dice.z);` )
      ( `  return mix(x, heart + uPage * slot, landed) + sin(3.1416*landed) * (dice - .5) * vec3(1.6, 1.6, 2.4);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD migration.
    result = VALUE #(
      ( `vec4 way(float u) {` )
      ( `  float x = clamp(u / uPathSeconds, 0., 1.) * 511., i = min(floor(x), 510.);` )
      ( `  return mix(texelFetch(uPath, ivec2(int(i), 0), 0), texelFetch(uPath, ivec2(int(i) + 1, 0), 0), x - i);` )
      ( `}` )
      ( `` )
      ( `vec3 migration(vec3 x, float train, float film) {` )
      ( `  float u = train - aTrain.x;` )
      ( `  flown = soft(-2.4 - .5*dice.y, .2, u);` )
      ( `  ink = 0.;` )
      ( `  if (flown <= 0.) return x;` )
      ( `  vec4 c = way(u), c1 = way(u + .06), c0 = way(u - .06);` )
      ( `  ink = c.w;` )
      ( `  vec3 dir = normalize(c1.xyz - c0.xyz + 1e-4);` )
      ( `  vec3 side = normalize(cross(dir, vec3(.05, .1, 1.)) + 1e-5), deep = cross(side, dir);` )
      ( `  float far = max(0., -c.z - 100.), wide = 1. + 5.*(1. - smoothstep(-1., 1.2, u)) + .012*far;` )
      ( `  // lines like those of geese: side by side, each a little behind the other, slowly changing places` )
      ( `  float line = aTrain.y - .5*(LINES - 1.), sway = film*.6 + aTrain.x*1.3;` )
      ( `  float off = line*.74 + .55*sin(sway + line*1.9) + .35*sin(aTrain.x*3.1 - film*1.2 + line*4.) + aTrain.z;` )
      ( `  vec3 y = c.xyz + side * off * wide + deep * (1.3*sin(line*2.4 + sway*.7) + .5*aTrain.w) * wide;` )
      ( `  y += .13*sin(film*(1.3 + 1.4*dice.zxy) + 6.283*dice);` )
      ( `  return mix(x, y, flown);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD flight_light.
    result = VALUE #(
      ( `// A wing is a flat thing: it shines when it is turned to us. Everyone holds it a little differently.` )
      ( `float wing_light(vec3 place, vec3 q, out float wing) {` )
      ( `  vec3 tilt = 5.5*(dice - .5) + 3.*sin(uTau[0]*(.7 + dice.zxy) + 6.283*dice.yzx) + vec3(0., .001, 0.);` )
      ( `  float face = abs(dot(normalize(body(uBank, q) + tilt), normalize(uEye - place)));` )
      ( `  // some strokes, then a moment of gliding` )
      ( `  float beat = .5 + .5*sin(uTau[0]*(31. + 14.*dice.y) + 40.*dice.x);` )
      ( `  float glide = smoothstep(-.2, .5, sin(uTau[0]*(1.1 + 1.3*dice.z) + 6.283*dice.y));` )
      ( `  wing = mix(1., .42 + 1.15*beat, glide);` )
      ( `  return face;` )
      ( `}` )
      ( `` )
      ( `// the swarm wakes with the first wave, every wave runs through it as light` )
      ( `float wave_light() {` )
      ( `  float glow = 0., awake = .26;` )
      ( `  for (int k = 0; k < WAVES; k++) {` )
      ( `    float way_ = length((aBody.xyz - uWave[k].xyz) * vec3(1., 1., .7));` )
      ( `    float age = uFilm[0] - uWave[k].w - way_ / uForce[k].x;` )
      ( `    if (k == 0) awake += .40 * soft(-.1, .25, age);` )
      ( `    if (age > -.12 && age < 8.) {` )
      ( `      glow += uForce[k].y * soft(-.12, .10, age) * (6.5*exp(-age*3.4) + 1.1*exp(-age*.9));` )
      ( `    }` )
      ( `  }` )
      ( `  return awake + .34 * soft(uScouts.x, uScouts.x + 3., uFilm[0]) + glow;` )
      ( `}` )
      ( `` )
      ( `// the page is read line by line: what is true stays lit` )
      ( `float row_light() {` )
      ( `  float row = 1.;` )
      ( `  if (!written) return row;` )
      ( `  if (aSlot.y < uRun.x && aSlot.y > uRun.y) {` )
      ( `    float line = floor((uRun.x - aSlot.y) / LINE_HEIGHT) * LINE_HEIGHT;` )
      ( `    float age = uFilm[0] - uRun.z - line * uRun.w - (aSlot.x + 3.05) / 22.;` )
      ( `    row = 1. + 2.6*soft(-.05, .05, age) * exp(-max(age, 0.)*3.) + .35*soft(0., .3, age);` )
      ( `  }` )
      ( `  for (int r = 0; r < ROWS; r++) {` )
      ( `    if (abs(aSlot.y - uRow[r].x) >= .1) continue;` )
      ( `    float name = step(aSlot.x, uRow[r].w), kind = uRow[r].z;` )
      ( `    float age = clamp(uFilm[0] - uRow[r].y - (kind > 1.5 ? 0. : .55) - (3.6 - aSlot.x) / 14., -1., 20.);` )
      ( `    float flash = soft(-.05, .05, age) * exp(-age*3.2);` )
      ( `    row = kind < -.5` )
      ( `      ? 1. + .8*flash - name*.62*soft(0., .5, age)` )
      ( `      : 1. + 2.6*flash*(1. + name) + soft(0., .3, age) * (kind > 1.5 ? 2.6 : .9*name*kind);` )
      ( `  }` )
      ( `  return row;` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD flight_main.
    result = VALUE #(
      ( `void main() {` )
      ( `  dice = fract(aBody.w * vec3(1., 37.73, 91.17));` )
      ( `  // is it on the page we read?` )
      ( `  written = aSlot.z == 0. && aSlot.w >= 0. && aSlot.x > -3.2 && aSlot.x < 4.8;` )
      ( `  landed = 0.; gone = 0.; flown = 0.; ink = 0.;` )
      ( `  vec3 p[2], q;` )
      ( `  for (int k = 1; k >= 0; k--) {` )
      ( `    float tau = uTau[k], film = uFilm[k];` )
      ( `    vec3 middle = uMiddle[k];` )
      ( `    q = wander(aBody.xyz, tau);` )
      ( `    vec3 x = middle + q + (k == 0 ? body(uBody0, q) : body(uBody1, q)) + restless(q, tau);` )
      ( `    x = scouting(x, middle, film);` )
      ( `    x = stepping(x, middle, film);` )
      ( `    x = guarding(x, middle, film);` )
      ( `    x = braiding(x, middle, film);` )
      ( `    x = tiling(x, middle, film);` )
      ( `    x = cloning(x, middle, film);` )
      ( `    x = parting(x, middle, film);` )
      ( `    x = breeze(x, q, middle, film);` )
      ( `    x = landing(x, uHeart[k], uRoom[k], film);` )
      ( `    p[k] = migration(x, uTrain[k], film);` )
      ( `  }` )
      ( `  float loud = float(aKind.z) / 255., wing;` )
      ( `  loud = loud*loud*8.;` )
      ( `  float face = wing_light(p[0], q, wing);` )
      ( `  float light = loud * wing * screen * work * (.22 + 1.25*face*face) * wave_light() * truth;` )
      ( `  light *= (1. + .9*sent) * (1. - .25*met);` )
      ( `  // while we read, the others step back into the dark` )
      ( `  float back = dot(p[0] - uHeart[0], uPage * vec3(0., 0., 1.));` )
      ( `  light *= mix(1., .05 + .10*smoothstep(12., 40., length(q - uHeartPlace)), uDim * (1. - landed));` )
      ( `  float page = loud * (1. + 1.2*sin(3.1416*gone)) * mix(1., .30, clamp(-back / 9., 0., 1.));` )
      ( `  if (gone > 0.) page *= smoothstep(2., 5.5, length(uEye - p[0]));` )
      ( `  light = mix(light, page, landed);` )
      ( `  light = mix(light, loud * wing * (.10 + .95*ink) * (.75 + .5*face), flown);` )
      ( `  oNow = vec4(p[0], light);` )
      ( `  oThen = vec4(p[1], landed*.99 + floor(row_light()*16.));   // both in one number` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD signs.
    result = VALUE #(
      ( `layout(location=0) in vec4 aSpot;   // place in the writing (in letter sizes), from left to right 0..1, dice` )
      ( `uniform int uSort;                  // 0: the greeting, 1: drops and sand, 2: stars` )
      ( `uniform float uFilm[2], uAt, uEm, uDrift[2], uGust;` )
      ( `uniform vec3 uPlace, uRight, uHorizon, uEye;` )
      ( `out vec4 oNow;` )
      ( `out vec4 oThen;` )
      ( `` )
      ( `// two thousand stars: one after the other comes out, flares up and stays. Too far away to pass by` )
      ( `vec4 star(vec3 dice, float film) {` )
      ( `  float a = mix(-1.15, .85, aSpot.x), h = mix(.035, .62, pow(aSpot.y, 1.15));` )
      ( `  float age = film - uAt - uEm*aSpot.z;` )
      ( `  float light = soft(0., .25, age) * (.10 + 1.5*pow(dice.y, 7.)) * (1. + 5.*exp(-max(age, 0.)*2.2));` )
      ( `  light *= (.82 + .18*sin(film*(1.2 + 3.*dice.x) + 40.*dice.z)) * smoothstep(.02, .20, h);` )
      ( `  return vec4(uEye + 250. * vec3(sin(a)*cos(h), sin(h), -cos(a)*cos(h)), light);` )
      ( `}` )
      ( `` )
      ( `// drops and sand that make the wind visible` )
      ( `vec4 drop(vec3 dice, float drift) {` )
      ( `  float x = fract(aSpot.x - drift*(.9 + .9*dice.x)/260.), y = .25 + 13.*aSpot.y*aSpot.y*aSpot.y;` )
      ( `  float light = .34 * uGust * dice.y * dice.y * (1. - .6*aSpot.y) * (.3 + dice.z);` )
      ( `  light *= smoothstep(0., .1, x) * smoothstep(1., .9, x);` )
      ( `  return vec4((x - .5) * 260., y + .5*sin(x*40. + 6.3*dice.y) * aSpot.y, -30. - 160.*aSpot.z, light);` )
      ( `}` )
      ( `` )
      ( `// the lights of the swarm come back from the horizon and stay` )
      ( `vec4 letter(vec3 dice, float film) {` )
      ( `  vec3 home = uPlace + uRight * aSpot.x * uEm + vec3(0., aSpot.y * uEm, 0.);` )
      ( `  home += .022 * sin(film*(1.1 + 1.6*dice) + 6.283*dice.zxy);` )
      ( `  float come = clamp((film - uAt - .9*abs(aSpot.z - .5) - .9*dice.x) / 2.1, 0., 1.);` )
      ( `  float e = 1. - pow(1. - come, 3.);` )
      ( `  vec3 dir = uHorizon + vec3(0., 3.*(dice.y - .5), 0.) - uEye;` )
      ( `  dir *= length(home - uEye) / length(dir);` )
      ( `  float light = soft(0., .25, come) * (.86 + .22*sin(film*(1.5 + 3.*dice.y) + 40.*dice.z));` )
      ( `  light *= 1. + .8*sin(3.1416*come);` )
      ( `  return vec4(mix(uEye + dir, home, e) + vec3(0., 2.2*sin(3.1416*e)*(dice.z - .2), 0.), light);` )
      ( `}` )
      ( `` )
      ( `void main() {` )
      ( `  vec3 dice = fract(aSpot.w * vec3(1., 37.73, 91.17));` )
      ( `  vec4 now, then;` )
      ( `  if (uSort == 2) {` )
      ( `    now = star(dice, uFilm[0]);` )
      ( `    then = star(dice, uFilm[1]);` )
      ( `  } else if (uSort == 1) {` )
      ( `    now = drop(dice, uDrift[0]);` )
      ( `    then = drop(dice, uDrift[1]);` )
      ( `    then.xyz = now.xyz + (then.xyz - now.xyz) * (2. + 2.*dice.y);  // drawn out long, to show the direction` )
      ( `  } else {` )
      ( `    now = letter(dice, uFilm[0]);` )
      ( `    then = letter(dice, uFilm[1]);` )
      ( `  }` )
      ( `  oNow = now;` )
      ( `  oThen = vec4(then.xyz, 0.);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD camera.
    result = VALUE #(
      ( `uniform vec3 uEye, uEyeThen;` )
      ( `uniform mat3 uView, uViewThen;      // columns: right, up, forward` )
      ( `uniform mat3 uPage;` )
      ( `uniform vec3 uHeart;` )
      ( `uniform vec2 uSize;` )
      ( `uniform float uZoom, uFocus, uIris, uLoud, uMirror;` )
      ( `vec3 see(vec3 p) { return (p - uEye) * uView; }` )
      ( `vec3 saw(vec3 p) { return (p - uEyeThen) * uViewThen; }` )
      ( `float haze(vec3 p, float z) { return exp(-z / 260.) * smoothstep(-1., 7., p.y); }` )
      ( `` )
      ( `// a landed character shines evenly; the pages behind the first one sink into the haze` )
      ( `float landing(float w) { return fract(w) / .99; }` )
      ( `float readable(vec3 p, float light, float w) {` )
      ( `  float z = dot(p - uHeart, uPage[2]);` )
      ( `  float behind = mix(1., .16, smoothstep(-.8, -4., z)) * exp(min(z, 0.) / 14.);` )
      ( `  return floor(w) / 16. * (.80 + .12*min(light, 1.5)) * behind;` )
      ( `}` )
      ( `` )
      ( `// the colours of an editor` )
      ( `vec3 ink(uint kind) {` )
      ( `  return kind == 0u ? vec3(1.30, .74, .34)   // keyword` )
      ( `       : kind == 1u ? vec3(1., .86, .67)     // name` )
      ( `       : kind == 2u ? vec3(1.30, .64, .46)   // literal` )
      ( `       : kind == 3u ? vec3(.46, .66, 1.05)   // comment` )
      ( `       : vec3(.72, .70, .68);                // sign` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD dot_vertex.
    result = VALUE #(
      ( `layout(location=0) in vec4 aNow;` )
      ( `layout(location=1) in vec4 aThen;` )
      ( `layout(location=2) in uvec4 aKind;` )
      ( `uniform float uFine, uMaxPoint, uShow;` )
      ( `flat out vec3 vLight;` )
      ( `flat out vec4 vShape;               // direction and half length, radius, size` )
      ( `void main() {` )
      ( `  gl_Position = vec4(2., 2., 2., 1.);` )
      ( `  gl_PointSize = 1.;` )
      ( `  vLight = vec3(0.);` )
      ( `  vShape = vec4(0.);` )
      ( `  vec3 now = aNow.xyz, then = aThen.xyz;` )
      ( `  if (uMirror > .5) { now.y = -now.y; then.y = -then.y; }` )
      ( `  vec3 c = see(now), d = saw(then);` )
      ( `  if (c.z < .5) return;` )
      ( `  vec2 s = c.xy / c.z * uZoom, m = s - d.xy / max(d.z, .5) * uZoom;` )
      ( `  float g = EM * uZoom / c.z, blur = uIris * abs(c.z - uFocus) / (c.z * uFocus) * uZoom;` )
      ( `  // from afar only the front row is there; the closer we come, the more birds we see` )
      ( `  float want = uShow * pow(g / 1.5, 3.05), seen = clamp((want - float(gl_VertexID)) / (.35*want), 0., 1.);` )
      ( `  if (seen <= 0.) return;` )
      ( `  float len = min(length(m), uMaxPoint * .5), big = smoothstep(3.5, 8., g);` )
      ( `  float r = min(sqrt(.72*uFine*uFine + .075*g*g + blur*blur), uMaxPoint * .22);` )
      ( `  float glyph = big * (1. - smoothstep(.25, .9, len / g)) * (1. - smoothstep(.22, .5, blur / g));` )
      ( `  float light = mix(aNow.w * uLoud, readable(aNow.xyz, aNow.w, aThen.w), landing(aThen.w));` )
      ( `  float energy = seen * light * .15 * g * g * (1. - glyph) * smoothstep(.5, 2.2, c.z);` )
      ( `  energy *= uMirror < .5 ? haze(now, c.z) : exp(-c.z / 200.);` )
      ( `  if (energy < 1e-4) return;` )
      ( `  float area = 3.1416*r*r + 2.*r*len;` )
      ( `  gl_Position = vec4(s / (.5*uSize), 0., 1.);` )
      ( `  gl_PointSize = 2.*(r*1.35 + 1.) + len;` )
      ( `  vLight = ink(aKind.y) * energy / area;` )
      ( `  vShape = vec4(len > .01 ? m / len : vec2(1., 0.), .5*len, r);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD dot_fragment.
    result = VALUE #(
      ( `flat in vec3 vLight;` )
      ( `flat in vec4 vShape;` )
      ( `out vec4 o;` )
      ( `uniform float uFine;` )
      ( `void main() {` )
      ( `  float r = vShape.w;` )
      ( `  vec2 p = (gl_PointCoord - .5) * vec2(1., -1.) * (2.*(r*1.35 + 1.) + 2.*vShape.z);` )
      ( `  float x = dot(p, vShape.xy), y = dot(p, vec2(-vShape.y, vShape.x));` )
      ( `  float d = length(vec2(max(abs(x) - vShape.z, 0.), y));` )
      ( `  float edge = r < 3.*uFine` )
      ( `    ? exp(-d*d / (r*r))` )
      ( `    : (1. - smoothstep(r*.88 - .6, r*1.06 + .6, d)) * (.82 + .3*smoothstep(.5*r, r, d));` )
      ( `  o = vec4(vLight * edge, 0.);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD marks_vertex.
    result = VALUE #(
      ( `layout(location=0) in vec4 aPlace;  // where; row of the name, or -1: a post` )
      ( `layout(location=1) in vec4 aLook;   // place in the strip or across the post; cover, light that falls on it` )
      ( `out vec4 vLook;` )
      ( `flat out float vRow;` )
      ( `flat out float vSoft;` )
      ( `void main() {` )
      ( `  vec3 p = aPlace.xyz;` )
      ( `  if (uMirror > .5) p.y = -p.y;` )
      ( `  vec3 c = see(p);` )
      ( `  vRow = aPlace.w;` )
      ( `  vLook = aLook;` )
      ( `  vSoft = 1.;` )
      ( `  if (uMirror > .5) vLook.w *= .4;` )
      ( `  if (aPlace.w < 0.) {              // a thin post never gets thinner than a pixel, only fainter` )
      ( `    vSoft = .11 * uZoom / max(c.z, 1.);` )
      ( `    vLook.x = aLook.x * (max(vSoft, .5) + .5);` )
      ( `    c.x += vLook.x * c.z / uZoom;` )
      ( `  }` )
      ( `  gl_Position = vec4(c.xy * uZoom / (.5*uSize), 0., c.z);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD marks_fragment.
    result = VALUE #(
      ( `in vec4 vLook;` )
      ( `flat in float vRow;` )
      ( `flat in float vSoft;` )
      ( `out vec4 o;` )
      ( `uniform sampler2D uNames;` )
      ( `void main() {` )
      ( `  float a = vRow < 0.` )
      ( `    ? clamp(vSoft + .5 - abs(vLook.x), 0., 1.) * min(1., 2.*vSoft)` )
      ( `    : texture(uNames, vec2(vLook.x, (vRow + vLook.y) / STRIPS)).r;` )
      ( `  o = vec4(vec3(.80, .92, 1.10) * a * vLook.w, a * vLook.z);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD glyph_vertex.
    result = VALUE #(
      ( `layout(location=0) in vec4 aNow;` )
      ( `layout(location=1) in vec4 aThen;` )
      ( `layout(location=2) in uvec4 aKind;` )
      ( `uniform float uFilmTime;` )
      ( `out vec2 vUv;` )
      ( `out float vTexel;` )
      ( `flat out vec3 vLight;` )
      ( `flat out vec2 vCell;` )
      ( `void main() {` )
      ( `  gl_Position = vec4(2., 2., 2., 1.);` )
      ( `  vUv = vec2(0.);` )
      ( `  vLight = vec3(0.);` )
      ( `  vCell = vec2(0.);` )
      ( `  vTexel = 1.;` )
      ( `  vec3 c = see(aNow.xyz), d = saw(aThen.xyz);` )
      ( `  if (c.z < .5) return;` )
      ( `  vec2 m = c.xy / c.z * uZoom - d.xy / max(d.z, .5) * uZoom;` )
      ( `  float g = EM * uZoom / c.z, blur = uIris * abs(c.z - uFocus) / (c.z * uFocus) * uZoom;` )
      ( `  float glyph = smoothstep(3.5, 8., g);` )
      ( `  glyph *= (1. - smoothstep(.25, .9, length(m) / g)) * (1. - smoothstep(.22, .5, blur / g));` )
      ( `  if (glyph < .004) return;` )
      ( `  vec2 k = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1)) * 2. - 1.;` )
      ( `  // free ones tumble a little, landed ones stand straight` )
      ( `  vec3 dice = fract(float(aKind.w) / 256. * vec3(1., 7.13, 13.7) + vec3(.1, .5, .8));` )
      ( `  float loose = 1. - landing(aThen.w);` )
      ( `  vec3 w = loose * vec3(.8, .9, .7) * sin(uFilmTime * (.5 + dice) + 6.283 * dice.yzx);` )
      ( `  vec3 cs = cos(w), sn = sin(w);` )
      ( `  mat3 rx = mat3(1., 0., 0., 0., cs.x, sn.x, 0., -sn.x, cs.x);` )
      ( `  mat3 ry = mat3(cs.y, 0., -sn.y, 0., 1., 0., sn.y, 0., cs.y);` )
      ( `  mat3 rz = mat3(cs.z, sn.z, 0., -sn.z, cs.z, 0., 0., 0., 1.);` )
      ( `  vec3 e = see(aNow.xyz + uPage * (rz * ry * rx * vec3(k * EM * .8, 0.)));` )
      ( `  if (e.z < .3) return;` )
      ( `  gl_Position = vec4(e.xy * uZoom / (.5*uSize), 0., e.z);` )
      ( `  vUv = vec2(k.x, -k.y) * .5 + .5;` )
      ( `  vCell = vec2(float(aKind.x % 10u), float(aKind.x / 10u));` )
      ( `  vTexel = blur * 1.1 * FIELD / (1.6 * g);` )
      ( `  float light = mix(aNow.w * uLoud, readable(aNow.xyz, aNow.w, aThen.w), landing(aThen.w));` )
      ( `  vLight = ink(aKind.y) * glyph * light * exp(-c.z / 260.) * smoothstep(.5, 2.2, c.z);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD glyph_fragment.
    result = VALUE #(
      ( `in vec2 vUv;` )
      ( `in float vTexel;` )
      ( `flat in vec3 vLight;` )
      ( `flat in vec2 vCell;` )
      ( `out vec4 o;` )
      ( `uniform sampler2D uAtlas;` )
      ( `void main() {` )
      ( `  vec2 t = vUv * FIELD;` )
      ( `  float px = max(length(dFdx(t)), length(dFdy(t)));` )
      ( `  float lod = log2(max(max(px * .75, vTexel), .5));` )
      ( `  vec2 lim = vec2(exp2(max(lod, 0.)) * .5 / FIELD);` )
      ( `  o = vec4(vLight * textureLod(uAtlas, (vCell + clamp(vUv, lim, 1. - lim)) / 10., lod).r, 0.);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD full_vertex.
    result = VALUE #(
      ( `out vec2 uv;` )
      ( `void main() {` )
      ( `  uv = vec2(gl_VertexID & 1, gl_VertexID >> 1) * 2.;` )
      ( `  gl_Position = vec4(uv * 2. - 1., 0., 1.);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD shrink_fragment.
    result = VALUE #(
      ( `in vec2 uv;` )
      ( `out vec4 o;` )
      ( `uniform sampler2D uIn;` )
      ( `uniform vec2 uStep;` )
      ( `vec3 read(float x, float y) { return texture(uIn, uv + uStep*vec2(x, y)).rgb; }` )
      ( `void main() {` )
      ( `  vec3 c = read(-.5, -.5) + read(.5, -.5) + read(-.5, .5) + read(.5, .5);` )
      ( `  c += read(-1.5, 0.) + read(1.5, 0.) + read(0., -1.5) + read(0., 1.5);` )
      ( `  o = vec4(.125 * c, 1.);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD grow_fragment.
    result = VALUE #(
      ( `in vec2 uv;` )
      ( `out vec4 o;` )
      ( `uniform sampler2D uIn;` )
      ( `uniform vec2 uStep;` )
      ( `uniform float uPart;` )
      ( `vec3 read(float x, float y) { return texture(uIn, uv + uStep*vec2(x, y)).rgb; }` )
      ( `void main() {` )
      ( `  vec3 c = 4. * read(0., 0.);` )
      ( `  c += 2. * (read(1., 0.) + read(-1., 0.) + read(0., 1.) + read(0., -1.));` )
      ( `  c += read(1., 1.) + read(-1., -1.) + read(1., -1.) + read(-1., 1.);` )
      ( `  o = vec4(c / 16. * uPart, 1.);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD evening.
    result = VALUE #(
      ( `in vec2 uv;` )
      ( `out vec4 o;` )
      ( `uniform sampler2D uLights, uGlow, uMirrorTex, uCloud, uRipple;` )
      ( `uniform vec3 uEye;` )
      ( `uniform mat3 uView;` )
      ( `uniform vec2 uSize;` )
      ( `uniform float uWarm, uZoom, uFilmTime, uBlur, uDusk, uFade, uGlowPart, uSeed, uDrift, uGust;` )
      ( `uniform vec2 uWay, uMove;           // how far we have come over the flat; how far during this exposure` )
      ( `// colours of things without light` )
      ( `const vec3 HAZE = vec3(.018, .023, .037), PLAIN = vec3(.020, .024, .036);` )
      ( `` )
      ( `vec3 sky(vec3 d, float detail) {` )
      ( `  float h = max(d.y, 0.), side = d.x / length(d.xz + 1e-4);` )
      ( `  float west = exp(-pow((side + .34) / .62, 2.));` )
      ( `  vec3 c = mix(vec3(.013, .024, .050), vec3(.0018, .0040, .0125), smoothstep(0., .55, h));` )
      ( `  c += uWarm * vec3(.050, .030, .040) * exp(-h*7.) * (.35 + .65*west);` )
      ( `  c += uWarm * vec3(.60, .215, .058) * exp(-h*21.) * west;` )
      ( `  if (detail > 0. && d.y > .004) {` )
      ( `    vec2 p = d.xz / (h + .085);` )
      ( `    float a = texture(uCloud, p * vec2(.020, .052) + vec2(uFilmTime*.00045, 0.)).r;` )
      ( `    float b = texture(uCloud, p * vec2(.062, .19) + vec2(uFilmTime*.0008, .37)).g;` )
      ( `    float k = smoothstep(.47, .80, a*.72 + b*.34) * smoothstep(.0, .09, h) * detail;` )
      ( `    vec3 lit = vec3(.011, .014, .026) + uWarm * vec3(.26, .085, .040) * exp(-h*9.) * west * (.4 + b);` )
      ( `    c = mix(c, lit, k * .78);` )
      ( `  }` )
      ( `  return c;` )
      ( `}` )
      ( `` )
      ( `float shore(float x) {` )
      ( `  float hills = .0085*texture(uCloud, vec2(x*.21 + .1, .37)).r + .0035*texture(uCloud, vec2(x*1.7, .71)).g;` )
      ( `  return .0045 + hills + .0052*pow(texture(uCloud, vec2(x*4.1, .13)).r, 3.);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD water.
    result = VALUE #(
      ( `vec3 water(vec3 d, float far) {` )
      ( `  vec2 p = uEye.xz + uWay + d.xz * far, px = dFdx(p), py = dFdy(p);` )
      ( `  // the water near us is blurred by the flight` )
      ( `  px += uMove * (dot(px, uMove) < 0. ? -1. : 1.);` )
      ( `  py += uMove * (dot(py, uMove) < 0. ? -1. : 1.);` )
      ( `  const vec2 FINE = vec2(.083, .067);` )
      ( `  vec2 r1 = textureGrad(uRipple, p*.021 + uFilmTime*vec2(.0021, .0034), px*.021, py*.021).rg - .5;` )
      ( `  vec2 r2 = textureGrad(uRipple, p*FINE + uFilmTime*vec2(-.006, .004), px*FINE, py*FINE).rg - .5;` )
      ( `  vec2 r3 = texture(uRipple, p*.0043 + .3).rg - .5;` )
      ( `  // sand banks: dull and dark between the films of water` )
      ( `  float bed = texture(uCloud, p*vec2(.0035, .0085) + .13).r*.65 + texture(uCloud, p*vec2(.019, .041)).g*.35;` )
      ( `  float dry = smoothstep(.50, .62, bed) * smoothstep(900., 60., far);` )
      ( `  // gusts run over the water as dull patches` )
      ( `  float wide = texture(uCloud, p*vec2(.0042, .016) + vec2(uDrift*.006, .31)).r;` )
      ( `  float fine = texture(uCloud, p*vec2(.021, .06) + vec2(uDrift*.021, .7)).g;` )
      ( `  float gust = uGust * smoothstep(.38, .72, wide*.7 + fine*.3);` )
      ( `  vec2 n = (r1*.55 + r2*.45 + r3*.3) * .085 * mix(1., 2.4, dry) * (1. + 2.6*gust);` )
      ( `  vec3 nn = normalize(vec3(n.x, 1., n.y)), r = reflect(d, nn);` )
      ( `  r.y = abs(r.y);` )
      ( `  float fresnel = .04 + .96*pow(1. - clamp(dot(-d, nn), 0., 1.), 5.);` )
      ( `  vec3 w = sky(normalize(r), .6) * mix(1., .35, dry) * (1. - .45*gust);` )
      ( `  vec2 off = vec2(n.x*.30, n.y*1.5);` )
      ( `  vec4 m = vec4(0.);` )
      ( `  for (int i = 0; i < 6; i++) {` )
      ( `    float k = (float(i) - 2.5) / 2.5;` )
      ( `    m += textureLod(uMirrorTex, uv + off*(1. + .5*k) + vec2(0., k*(.006 + .03*dry)), 0.);` )
      ( `  }` )
      ( `  m /= 6.;` )
      ( `  w *= 1. - .65*min(m.a, 1.)*(1. - .7*dry);` )
      ( `  w = w * mix(.25, 1., fresnel) + m.rgb * mix(.75, 1.25, fresnel) * mix(1., .30, dry);` )
      ( `  w += vec3(.010, .009, .010) * dry;` )
      ( `  vec3 distant = HAZE + uWarm*vec3(.085, .034, .018)*exp(-pow((d.x + .34)/.62, 2.));` )
      ( `  return mix(w, distant, 1. - exp(-far / 620.));` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD picture_main.
    result = VALUE #(
      ( `void main() {` )
      ( `  vec3 d = normalize(uView * vec3((uv - .5) * uSize / uZoom, 1.));` )
      ( `  float edge = max(uBlur, 1.2 / uZoom);` )
      ( `  vec3 c = sky(d, 1.);` )
      ( `  // the far bank` )
      ( `  float bank = shore(d.x / max(-d.z, .1));` )
      ( `  c = mix(c, mix(vec3(.013, .016, .024), HAZE, .42), 1. - smoothstep(bank - edge, bank + edge, d.y));` )
      ( `  if (d.y < edge) c = mix(water(d, -uEye.y / min(d.y, -.0006)), c, smoothstep(-edge, edge*.3, d.y));` )
      ( `  // low haze drifting over the water` )
      ( `  float band = exp(-pow((d.y - .012) / (.030 + uBlur), 2.));` )
      ( `  float drift = texture(uCloud, vec2(d.x*.42 + uDrift*.0026, d.y*1.7 + .2)).r;` )
      ( `  vec3 low = HAZE*1.25 + uWarm*vec3(.11, .042, .022)*exp(-pow((d.x + .34)/.55, 2.));` )
      ( `  c = mix(c, low, band * (.25 + .6*drift) * .75 * (1. - .5*uGust));` )
      ( `  vec4 near = texture(uLights, uv);` )
      ( `  c = mix(c, PLAIN, min(near.a, 1.));` )
      ( `  // sand flies low over the flat` )
      ( `  float sand = texture(uCloud, vec2(d.x*1.6 + uDrift*.013, d.y*31. + .1)).g;` )
      ( `  sand *= texture(uCloud, vec2(d.x*4.9 + uDrift*.034, d.y*77.)).r;` )
      ( `  vec3 dust = vec3(.052, .032, .028) * (.3 + uWarm*.7) * smoothstep(.10, .55, sand);` )
      ( `  c += uGust * dust * exp(-pow((d.y + .030) / .022, 2.));` )
      ( `  c *= uDusk;` )
      ( `  // lights, and the air around them` )
      ( `  c += near.rgb + texture(uGlow, uv).rgb * uGlowPart * (.7 + .6*drift);` )
      ( `  // lens and film` )
      ( `  vec2 v = (uv - .5) * vec2(1., .62);` )
      ( `  c *= 1. - .85*dot(v, v)*1.6;` )
      ( `  c = 1. - exp(-c * 1.35);` )
      ( `  c = pow(c, vec3(1. / 2.2));` )
      ( `  c = mix(c, c*c*(3. - 2.*c), .45);` )
      ( `  vec2 grain = chance(uvec2(gl_FragCoord.xy), uint(uSeed));` )
      ( `  c += (grain.x + grain.y - 1.) * (.009 + .015*(1. - smoothstep(0., .5, c)));` )
      ( `  o = vec4(c * uFade, 1.);` )
      ( `}` ) ).
  ENDMETHOD.

ENDCLASS.


"! The stage: the script that runs in the browser. It draws the lights, makes the sound and minds the keys.
"! What happens in the film it only knows from the numbers of lcl_film.
CLASS lcl_browser DEFINITION FINAL CREATE PRIVATE.

  PUBLIC SECTION.
    CLASS-METHODS script
      RETURNING
        VALUE(result) TYPE string.

  PRIVATE SECTION.
    CLASS-METHODS shaders
      RETURNING
        VALUE(result) TYPE string.

    "! Arithmetic, own random numbers and smooth noise
    CLASS-METHODS tools
      RETURNING
        VALUE(result) TYPE string_table.

    "! Talks to the ABAP class. Every answer comes from the same address
    CLASS-METHODS server
      RETURNING
        VALUE(result) TYPE string_table.

    "! The rows of numbers from ABAP, and every moment between two of them
    CLASS-METHODS reel
      RETURNING
        VALUE(result) TYPE string_table.

    "! The ABAP text whose characters are the swarm, coloured as in every editor
    CLASS-METHODS text
      RETURNING
        VALUE(result) TYPE string_table.

    "! Pictures of all characters and of the names beside the way
    CLASS-METHODS letters
      RETURNING
        VALUE(result) TYPE string_table.

    "! 420,000 lights, and every one of them is a character of the ABAP text
    CLASS-METHODS crowd
      RETURNING
        VALUE(result) TYPE string_table.

    "! The only writing in the film that shines: a row of small lights at the far shore
    CLASS-METHODS greeting
      RETURNING
        VALUE(result) TYPE string_table.

    "! Small helpers around WebGL 2
    CLASS-METHODS graphics
      RETURNING
        VALUE(result) TYPE string_table.

    "! Two maps drawn once, clouds and ripples. Both repeat without a seam
    CLASS-METHODS maps
      RETURNING
        VALUE(result) TYPE string_table.

    "! Programs, buffers and textures: everything the graphics card needs before the first picture
    CLASS-METHODS set_up
      RETURNING
        VALUE(result) TYPE string_table.

    "! Names and posts as they are seen from the way: a list of rectangles, six corners each
    CLASS-METHODS marks
      RETURNING
        VALUE(result) TYPE string_table.

    "! One picture of the film: move everybody, draw the lights, add the air around them, develop
    CLASS-METHODS draw
      RETURNING
        VALUE(result) TYPE string_table.

    "! Everything we hear is computed before it is played. So it stays in step with the picture
    CLASS-METHODS studio
      RETURNING
        VALUE(result) TYPE string_table.

    "! The instruments. What they play, and when, comes from ABAP
    CLASS-METHODS music
      RETURNING
        VALUE(result) TYPE string_table.

    "! The music is ready at once. The wings follow section by section, as ABAP sends the movement
    CLASS-METHODS sound
      RETURNING
        VALUE(result) TYPE string_table.

    "! Fetches the film section by section while it is already running
    CLASS-METHODS loading
      RETURNING
        VALUE(result) TYPE string_table.

    "! Size of the picture, the start screen and what is written on it
    CLASS-METHODS screen
      RETURNING
        VALUE(result) TYPE string_table.

    "! Clock, sound card and keys
    CLASS-METHODS player
      RETURNING
        VALUE(result) TYPE string_table.

    "! Puts everything together
    CLASS-METHODS start
      RETURNING
        VALUE(result) TYPE string_table.
ENDCLASS.


CLASS lcl_browser IMPLEMENTATION.

  METHOD script.
    DATA(rows) = VALUE string_table( ( `'use strict';` )
                                     ( shaders( ) )
                                     ( LINES OF tools( ) )
                                     ( LINES OF server( ) )
                                     ( LINES OF reel( ) )
                                     ( LINES OF text( ) )
                                     ( LINES OF letters( ) )
                                     ( LINES OF crowd( ) )
                                     ( LINES OF greeting( ) )
                                     ( LINES OF graphics( ) )
                                     ( LINES OF maps( ) )
                                     ( LINES OF set_up( ) )
                                     ( LINES OF marks( ) )
                                     ( LINES OF draw( ) )
                                     ( LINES OF studio( ) )
                                     ( LINES OF music( ) )
                                     ( LINES OF sound( ) )
                                     ( LINES OF loading( ) )
                                     ( LINES OF screen( ) )
                                     ( LINES OF player( ) )
                                     ( LINES OF start( ) ) ).
    result = concat_lines_of( table = rows
                              sep   = |\n| ).
  ENDMETHOD.

  METHOD shaders.
    LOOP AT lcl_shaders=>all( ) INTO DATA(shader).
      DATA(code) = concat_lines_of( table = shader-code
                                    sep   = |\n| ).
      result = |{ result }  { shader-name }: `{ code }`,\n|.
    ENDLOOP.
    result = |const SHADERS = \{\n{ result }\};|.
  ENDMETHOD.

  METHOD tools.
    result = VALUE #(
      ( `const clamp = (x, low = 0, high = 1) => Math.min(high, Math.max(low, x));` )
      ( `const mix = (a, b, k) => a + (b - a) * k;` )
      ( `const smooth = (k) => k * k * k * (k * (k * 6 - 15) + 10);` )
      ( `const ease = (from, till, x) => smooth(clamp((x - from) / (till - from)));` )
      ( `const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];` )
      ( `const unit = (a) => {` )
      ( `  const length = Math.hypot(...a) || 1;` )
      ( `  return a.map((x) => x / length);` )
      ( `};` )
      ( `` )
      ( `// own random numbers: the same picture on every machine` )
      ( `function dice(seed) {` )
      ( `  let s = seed >>> 0;` )
      ( `  const next = () => {` )
      ( `    s = (s + 0x9e3779b9) >>> 0;` )
      ( `    let z = Math.imul(s ^ (s >>> 16), 0x21f0aaad);` )
      ( `    z = Math.imul(z ^ (z >>> 15), 0x735a2d97);` )
      ( `    return ((z ^ (z >>> 15)) >>> 0) / 4294967296;` )
      ( `  };` )
      ( `  next.bell = () => Math.sqrt(-2 * Math.log(1 - next())) * Math.cos(6.283185307 * next());` )
      ( `  return next;` )
      ( `}` )
      ( `` )
      ( `// smooth noise in space, -1..1` )
      ( `const cloudy = (() => {` )
      ( `  const random = dice(78);` )
      ( `  const grid = Float32Array.from({ length: 32 ** 3 }, () => random() * 2 - 1);` )
      ( `  const at = (x, y, z) => grid[(x & 31) + 32 * (y & 31) + 1024 * (z & 31)];` )
      ( `  const soft = (u) => u * u * (3 - 2 * u);` )
      ( `  return (x, y, z) => {` )
      ( `    const [i, j, k] = [Math.floor(x), Math.floor(y), Math.floor(z)];` )
      ( `    const [u, v, w] = [soft(x - i), soft(y - j), soft(z - k)];` )
      ( `    const row = (b, c) => mix(at(i, j + b, k + c), at(i + 1, j + b, k + c), u);` )
      ( `    return mix(mix(row(0, 0), row(1, 0), v), mix(row(0, 1), row(1, 1), v), w);` )
      ( `  };` )
      ( `})();` ) ).
  ENDMETHOD.

  METHOD server.
    result = VALUE #(
      ( `const PATIENCE = 90000; // milliseconds for one answer` )
      ( `const sleep = (milliseconds) => new Promise((done) => setTimeout(done, milliseconds));` )
      ( `` )
      ( `// Whoever opens the film with "?sap-client=100" wants that client for every question.` )
      ( `const wish = new URLSearchParams(location.search).get('sap-client') ?? '';` )
      ( `const address = /^\d{1,3}$/.test(wish) ? ``?sap-client=${wish}&part=`` : '?part=';` )
      ( `` )
      ( `// A system that guards its services hands out a token with the first answer and wants it back.` )
      ( `let token = 'fetch';` )
      ( `` )
      ( `async function ask(part, read, options = {}) {` )
      ( `  const headers = { ...options.headers, 'x-csrf-token': token };` )
      ( `  const signal = AbortSignal.timeout(PATIENCE);` )
      ( `  const response = await fetch(address + part, { ...options, headers, signal });` )
      ( `  const given = response.headers.get('x-csrf-token');` )
      ( `  if (given && given.toLowerCase() !== 'required') token = given;` )
      ( `  if (!response.ok)` )
      ( `    throw Object.assign(new Error(part + ': ' + response.status), { status: response.status });` )
      ( `  return read(response);` )
      ( `}` )
      ( `` )
      ( `// Something may go wrong on the way, so everything is asked twice before we give up.` )
      ( `async function askTwice(...question) {` )
      ( `  try {` )
      ( `    return await ask(...question);` )
      ( `  } catch (error) {` )
      ( `    console.warn(String(error));` )
      ( `    await sleep(700);` )
      ( `    if (error.status === 403) {` )
      ( `      token = 'fetch';` )
      ( `      await ask('source', (response) => response.text());` )
      ( `    }` )
      ( `    return ask(...question);` )
      ( `  }` )
      ( `}` )
      ( `` )
      ( `const askHeader = () => askTwice('header', (response) => response.json());` )
      ( `const askSource = () => askTwice('source', (response) => response.text());` )
      ( `` )
      ( `// ABAP remembers nothing: it gives us its state, and we hand it back with the next question.` )
      ( `const askSection = (number, state) =>` )
      ( `  askTwice(` )
      ( `    'section&number=' + number,` )
      ( `    async (response) => {` )
      ( `      const { content, state } = await response.json();` )
      ( `      const whole =` )
      ( `        content.rows.length > 0 && content.rows.every((row) => row.length === reel.row.length);` )
      ( `      const isLast = number === reel.sections - 1; // nothing follows it, so it has no state` )
      ( `      if (!whole || !content.bodies.length || !(state || isLast)) {` )
      ( `        throw new Error('Section ' + number + ' is not complete');` )
      ( `      }` )
      ( `      return { content, state };` )
      ( `    },` )
      ( `    { method: 'POST', headers: { 'content-type': 'text/plain; charset=utf-8' }, body: state },` )
      ( `  );` ) ).
  ENDMETHOD.

  METHOD reel.
    result = VALUE #(
      ( `const reel = { rows: [], bodies: [], names: [] };` )
      ( `` )
      ( `// weights of four neighbours for a curve through all of them` )
      ( `const weights = (k) => [` )
      ( `  -0.5 * k ** 3 + k ** 2 - 0.5 * k,` )
      ( `  1.5 * k ** 3 - 2.5 * k ** 2 + 1,` )
      ( `  -1.5 * k ** 3 + 2 * k ** 2 + 0.5 * k,` )
      ( `  0.5 * k ** 3 - 0.5 * k ** 2,` )
      ( `];` )
      ( `function neighbours(list, x) {` )
      ( `  const last = list.length - 1;` )
      ( `  const first = clamp(Math.floor(x), 0, last - 1);` )
      ( `  const rows = [Math.max(first - 1, 0), first, first + 1, Math.min(first + 2, last)].map((i) => list[i]);` )
      ( `  return { rows, w: weights(clamp(x - first)) };` )
      ( `}` )
      ( `` )
      ( `// everything ABAP says about one moment, by name` )
      ( `function rowAt(t) {` )
      ( `  const { rows, w } = neighbours(reel.rows, Math.max(0, t) * reel.ticks);` )
      ( `  const row = {};` )
      ( `  reel.row.forEach((name, i) => {` )
      ( `    row[name] = w[0] * rows[0][i] + w[1] * rows[1][i] + w[2] * rows[2][i] + w[3] * rows[3][i];` )
      ( `  });` )
      ( `  const look = unit([row.lookX, row.lookY, row.lookZ]);` )
      ( `  const right = unit(cross(look, [Math.sin(row.roll), Math.cos(row.roll), 0]));` )
      ( `  row.eye = [row.eyeX, row.eyeY, row.eyeZ];` )
      ( `  row.heart = [row.heartX, row.heartY, row.heartZ];` )
      ( `  row.way = [row.wayX, 0, row.wayZ];` )
      ( `  row.right = right;` )
      ( `  row.up = cross(right, look);` )
      ( `  row.view = [...right, ...row.up, ...look];` )
      ( `  return row;` )
      ( `}` )
      ( `` )
      ( `// The body of the swarm: its middle, and how far every node is away from its place at rest, in metres.` )
      ( `// "bank" is the direction in which a bird leans.` )
      ( `function bodyAt(t, nodes, middle, bank) {` )
      ( `  const { rows, w } = neighbours(reel.bodies, Math.max(0, t) * reel.states);` )
      ( `  const [a, b, c, d] = rows;` )
      ( `  const force = (reel.states * reel.states) / 100;` )
      ( `  const k = clamp((t * reel.states) % 1);` )
      ( `  for (let axis = 0; axis < 3; axis++) {` )
      ( `    middle[axis] = (w[0] * a[axis] + w[1] * b[axis] + w[2] * c[axis] + w[3] * d[axis]) / 100;` )
      ( `    const gravity = axis === 1 ? 9.8 : 0;` )
      ( `    for (let i = 3 + axis, o = axis; i < a.length; i += 3, o += 4) {` )
      ( `      nodes[o] = (w[0] * a[i] + w[1] * b[i] + w[2] * c[i] + w[3] * d[i]) / 100;` )
      ( `      if (!bank) continue;` )
      ( `      const before = a[i] + a[axis] - 2 * (b[i] + b[axis]) + c[i] + c[axis];` )
      ( `      const after = b[i] + b[axis] - 2 * (c[i] + c[axis]) + d[i] + d[axis];` )
      ( `      bank[o] = gravity + force * mix(before, after, k);` )
      ( `    }` )
      ( `  }` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD text.
    result = VALUE #(
      ( `const EM = 0.15; // size of a character in metres` )
      ( `const ADVANCE = 0.09;` )
      ( `const LINE_HEIGHT = 0.205;` )
      ( `const LEFT = 3.05; // left edge of the page` )
      ( `const FONT = 'ui-monospace,"SF Mono",Menlo,Consolas,"DejaVu Sans Mono","Liberation Mono",monospace';` )
      ( `const [KEYWORD, NAME, LITERAL, COMMENT, SIGN] = [0, 1, 2, 3, 4];` )
      ( `` )
      ( `function kindOf(word) {` )
      ( `  if (/^['``\d]/.test(word)) return LITERAL;` )
      ( `  if (/^[A-Z][A-Z_]*$/.test(word)) return KEYWORD;` )
      ( `  return /^[A-Za-z_<]/.test(word) ? NAME : SIGN;` )
      ( `}` )
      ( `` )
      ( `function colour(line) {` )
      ( `  const kinds = new Uint8Array(line.length).fill(NAME);` )
      ( `  if (/^\s*"/.test(line)) return { line, kinds: kinds.fill(COMMENT) };` )
      ( `  for (const { 0: word, index } of line.matchAll(` )
      ( `    /'[^']*'|``[^``]*``|[A-Za-z_<][\w>]*(?:-[a-z]\w*)*|\d+|[^\s\w]/g,` )
      ( `  )) {` )
      ( `    kinds.fill(kindOf(word), index, index + word.length);` )
      ( `  }` )
      ( `  return { line, kinds };` )
      ( `}` )
      ( `` )
      ( `const text = { lines: [], page: null };` )
      ( `const lineOf = (needle) =>` )
      ( `  Math.max(` )
      ( `    0,` )
      ( `    text.lines.findIndex(({ line }) => line.includes(needle)),` )
      ( `  );` )
      ( `const centreLine = () => lineOf(reel.code.method) + reel.code.centre;` )
      ( `` )
      ( `// What happens on the page: rows that light up, pieces that are no longer needed, and the rule that runs` )
      ( `function readPage() {` )
      ( `  const rows = [];` )
      ( `  const cuts = [];` )
      ( `  const { method, run } = reel.code;` )
      ( `  const x = (column) => (column - 0.5) * ADVANCE - LEFT;` )
      ( `  const y = (number) => (centreLine() - number) * LINE_HEIGHT;` )
      ( `  const find = (needle, after) =>` )
      ( `    text.lines.findIndex(({ line }, i) => i > after && line.includes(needle));` )
      ( `  for (const [needle, at, truth] of reel.code.rows) {` )
      ( `    const number = find(needle, lineOf(method));` )
      ( `    const { line } = text.lines[number];` )
      ( `    rows.push([y(number), at, truth, x(Math.max(0, line.indexOf(' =', needle.length - 3)))]);` )
      ( `    const cut = (from, length, later) => cuts.push([y(number), x(from), x(from + length), at + later]);` )
      ( `    const wrapping = line.indexOf('xsdbool( ');` )
      ( `    if (wrapping > 0) {` )
      ( `      cut(wrapping, 9, 0);` )
      ( `      cut(line.lastIndexOf(' ).'), 2, 0.12);` )
      ( `    }` )
      ( `    [...line.matchAll(/ = abap_true/g)].forEach(({ 0: piece, index }, i) =>` )
      ( `      cut(index, piece.length, i * 0.22),` )
      ( `    );` )
      ( `  }` )
      ( `  const top = lineOf(run.from);` )
      ( `  const end = find(run.till, top);` )
      ( `  const light = [y(top) + LINE_HEIGHT / 2, y(end) - LINE_HEIGHT / 2, run.at, run.line / LINE_HEIGHT];` )
      ( `  return { rows, cuts, light };` )
      ( `}` )
      ( `` )
      ( `function readText(source) {` )
      ( `  text.lines = source.replace(/\s+$/, '').split('\n').map(colour);` )
      ( `  text.page = readPage();` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD letters.
    result = VALUE #(
      ( `const FIELD = 128; // pixels for one character, 10 x 10 fields` )
      ( `const STRIP = { width: 1408, height: 128, size: 100, count: 16 };` )
      ( `` )
      ( `function paper(width, height, size, options) {` )
      ( `  const canvas = document.createElement('canvas');` )
      ( `  const pen = canvas.getContext('2d', options);` )
      ( `  canvas.width = width;` )
      ( `  canvas.height = height;` )
      ( `  pen.fillRect(0, 0, width, height);` )
      ( `  pen.font = ``400 ${size}px ${FONT}``;` )
      ( `  pen.textAlign = 'center';` )
      ( `  pen.fillStyle = '#fff';` )
      ( `  // every font shall be as wide as the text expects it` )
      ( `  const squeeze = Math.min(1.12, (size * ADVANCE) / EM / pen.measureText('M').width);` )
      ( `  const write = (character, x, y) => {` )
      ( `    pen.setTransform(squeeze, 0, 0, 1, x, y);` )
      ( `    pen.fillText(character, 0, 0);` )
      ( `  };` )
      ( `  return { canvas, pen, write };` )
      ( `}` )
      ( `` )
      ( `function drawAtlas() {` )
      ( `  const size = 80;` )
      ( `  const { canvas, write } = paper(FIELD * 10, FIELD * 10, size);` )
      ( `  for (let i = 0; i < 94; i++) {` )
      ( `    const row = Math.floor(i / 10);` )
      ( `    write(String.fromCharCode(33 + i), ((i % 10) + 0.5) * FIELD, (row + 0.5) * FIELD + size * 0.33);` )
      ( `  }` )
      ( `  return canvas;` )
      ( `}` )
      ( `` )
      ( `function drawNames(names) {` )
      ( `  const { width, height, size, count } = STRIP;` )
      ( `  const { canvas, write } = paper(width, height * count, size);` )
      ( `  names.forEach((name, row) => {` )
      ( `    [...name].forEach((character, i) => {` )
      ( `      const x = width / 2 + ((i - (name.length - 1) / 2) * ADVANCE * size) / EM;` )
      ( `      write(character, x, (row + 0.76) * height);` )
      ( `    });` )
      ( `  });` )
      ( `  return canvas;` )
      ( `}` )
      ( `` )
      ( `// the names of all signs, then what was written on them before` )
      ( `function namesOfSigns() {` )
      ( `  const old = reel.marks` )
      ( `    .filter((mark) => mark.flip)` )
      ( `    .map(({ name, before }) =>` )
      ( `      before.padStart(Math.ceil((name.length + before.length) / 2)).padEnd(name.length),` )
      ( `    );` )
      ( `  return [...reel.marks.map(({ name }) => name), ...old];` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD crowd.
    result = VALUE #(
      ( `const COUNT = 420000;` )
      ( `const FRONT = 26000; // those that carry the picture from afar come first` )
      ( `const TRAIN = 10.7; // seconds from the first to the last light in the train` )
      ( `const TRAIN_LINES = 5; // side by side` )
      ( `const crowd = {` )
      ( `  body: new Float32Array(COUNT * 4),` )
      ( `  slot: new Float32Array(COUNT * 4),` )
      ( `  train: new Float32Array(COUNT * 4),` )
      ( `  kind: new Uint8Array(COUNT * 4),` )
      ( `};` )
      ( `` )
      ( `const inside = (x, y, z) => {` )
      ( `  const d = Math.sqrt((x / 46) ** 2 + (y / 17) ** 2 + (z / 18) ** 2);` )
      ( `  return d < 0.72 || d < 1 + 0.42 * cloudy(x / 17 + 5, y / 13, z / 13);` )
      ( `};` )
      ( `` )
      ( `// how many lights are in every box of 5 metres: nowhere shall be too many` )
      ( `const boxes = {` )
      ( `  filled: new Uint16Array(26 * 12 * 12),` )
      ( `  full: 1050,` )
      ( `  at(x, y, z) {` )
      ( `    const [i, j, k] = [` )
      ( `      clamp(Math.floor(x / 5 + 13), 0, 25),` )
      ( `      clamp(Math.floor(y / 5 + 6), 0, 11),` )
      ( `      z / 5 + 6,` )
      ( `    ];` )
      ( `    return i + 26 * (j + 12 * clamp(Math.floor(k), 0, 11));` )
      ( `  },` )
      ( `  isFull(x, y, z) {` )
      ( `    return this.filled[this.at(x, y, z)] > this.full;` )
      ( `  },` )
      ( `};` )
      ( `` )
      ( `// Order of the lights: a mixed front row first, then everybody who has a place in the text, then the free` )
      ( `// ones. From afar only the front row is drawn. So we see single birds, not smoke.` )
      ( `function makeQueue(random) {` )
      ( `  let front = 0;` )
      ( `  let others = FRONT;` )
      ( `  let share = 0;` )
      ( `  const next = () => {` )
      ( `    share += FRONT / COUNT;` )
      ( `    if (front < FRONT && share >= 1) {` )
      ( `      share -= 1;` )
      ( `      return front++;` )
      ( `    }` )
      ( `    return others < COUNT ? others++ : front++;` )
      ( `  };` )
      ( `  const put = ([x, y, z], slot, glyph, kind) => {` )
      ( `    const i = next();` )
      ( `    const bell = random.bell();` )
      ( `    const loud =` )
      ( `      i < FRONT` )
      ( `        ? clamp(Math.exp(bell * 0.62 + 0.42), 0.35, 7.9)` )
      ( `        : clamp(Math.exp(bell * 0.6 - 0.9), 0.05, 1.6);` )
      ( `    crowd.body.set([x, y, z, random()], i * 4);` )
      ( `    crowd.slot.set(slot, i * 4);` )
      ( `    crowd.kind.set([glyph, kind, Math.sqrt(loud / 8) * 255, random() * 256], i * 4);` )
      ( `    boxes.filled[boxes.at(x, y, z)]++;` )
      ( `    put.count++;` )
      ( `  };` )
      ( `  put.count = 0;` )
      ( `  return put;` )
      ( `}` )
      ( `` )
      ( `// characters that belong to a line: layers of the same class, one behind the other` )
      ( `const LAYERS = [` )
      ( `  { z: 0, width: 17, height: 8.5, shift: 0 },` )
      ( `  { z: -4.2, width: 19, height: 9.5, shift: 3.1 },` )
      ( `  { z: -9.5, width: 22, height: 11, shift: 5.2 },` )
      ( `  { z: -16, width: 25, height: 12.5, shift: 1.4 },` )
      ( `  { z: -24, width: 27, height: 14, shift: 6.3 },` )
      ( `];` )
      ( `const PAGE_WIDTH = 8.1;` )
      ( `` )
      ( `function startOf(x, y, random) {` )
      ( `  const [heartX, heartY] = reel.heart;` )
      ( `  for (let tries = 0; ; tries++) {` )
      ( `    const far = 1 + tries * 0.12;` )
      ( `    const place = [` )
      ( `      heartX + x + random.bell() * far,` )
      ( `      heartY + y * 1.1 + random.bell() * far,` )
      ( `      (random() * 2 - 1) * 17,` )
      ( `    ];` )
      ( `    if (tries === 39 || (inside(...place) && !boxes.isFull(...place))) return place;` )
      ( `  }` )
      ( `}` )
      ( `` )
      ( `function* fillPages(put, random) {` )
      ( `  const middle = centreLine();` )
      ( `  const count = text.lines.length;` )
      ( `  for (const [number, { z, width, height, shift }] of LAYERS.entries()) {` )
      ( `    for (let page = -5; page <= 5; page++) {` )
      ( `      for (let row = Math.ceil(-height / LINE_HEIGHT); row <= height / LINE_HEIGHT; row++) {` )
      ( `        const index = (middle + row + page * 67 + number * 41) % count;` )
      ( `        const { line, kinds } = text.lines[(index + count) % count];` )
      ( `        for (let c = 0; c < line.length; c++) {` )
      ( `          const x = page * PAGE_WIDTH + shift - LEFT + c * ADVANCE;` )
      ( `          const y = -row * LINE_HEIGHT;` )
      ( `          if (line[c] === ' ' || Math.abs(x) > width || put.count >= COUNT * 0.6) continue;` )
      ( `          const start = startOf(x, y, random);` )
      ( `          const late = 0.7 * clamp(Math.hypot(x, y) / 14) + 0.3 * random();` )
      ( `          put(start, [x, y, z, late], line.charCodeAt(c) - 33, kinds[c]);` )
      ( `        }` )
      ( `      }` )
      ( `    }` )
      ( `    yield;` )
      ( `  }` )
      ( `}` )
      ( `` )
      ( `// all others fly freely through the whole body, in clouds and gaps` )
      ( `function* fillSky(put, random) {` )
      ( `  const characters = text.lines.flatMap(({ line, kinds }) =>` )
      ( `    [...line].flatMap((character, c) => (character === ' ' ? [] : [[line.charCodeAt(c) - 33, kinds[c]]])),` )
      ( `  );` )
      ( `  let next = 0;` )
      ( `  while (put.count < COUNT) {` )
      ( `    const [x, y, z] = [(random() * 2 - 1) * 56, (random() * 2 - 1) * 23, (random() * 2 - 1) * 24];` )
      ( `    if (!inside(x, y, z)) continue;` )
      ( `    const cloud = 0.9 * cloudy(x / 8, y / 7 + 9, z / 7) + 0.5 * cloudy(x / 3.4 + 40, y / 3.2, z / 3.2);` )
      ( `    if (random() > clamp(0.5 + cloud, 0.12, 1)) continue;` )
      ( `    if (boxes.isFull(x, y, z) && random() < 0.98) continue;` )
      ( `    next = (next + 1) % characters.length;` )
      ( `    put([x, y, z], [0, 0, 0, -1], ...characters[next]);` )
      ( `    if (put.count % 32768 === 0) yield;` )
      ( `  }` )
      ( `}` )
      ( `` )
      ( `// Place in the train that flies the number: who is near the exit leaves first, in long lines like geese.` )
      ( `function lineUp(from, till, random) {` )
      ( `  const count = till - from;` )
      ( `  const order = new Float64Array(count);` )
      ( `  for (let i = 0; i < count; i++) {` )
      ( `    const x = crowd.body[(from + i) * 4];` )
      ( `    const y = crowd.body[(from + i) * 4 + 1];` )
      ( `    order[i] = Math.round((200 - x - 0.5 * y + random.bell() * 7) * 1000) * 1048576 + i;` )
      ( `  }` )
      ( `  order.sort();` )
      ( `  order.forEach((key, place) => {` )
      ( `    const line = Math.floor(random() * TRAIN_LINES);` )
      ( `    const stray = random() < 0.12 ? random.bell() * 1.1 : 0;` )
      ( `    const late = ((place + random()) / count) * TRAIN;` )
      ( `    crowd.train.set(` )
      ( `      [late, line, random.bell() * 0.13 + stray, random.bell()],` )
      ( `      (from + (key % 1048576)) * 4,` )
      ( `    );` )
      ( `  });` )
      ( `}` )
      ( `` )
      ( `function* gather() {` )
      ( `  const random = dice(2027);` )
      ( `  const put = makeQueue(random);` )
      ( `  yield* fillPages(put, random);` )
      ( `  yield* fillSky(put, random);` )
      ( `  lineUp(0, FRONT, random);` )
      ( `  yield;` )
      ( `  lineUp(FRONT, COUNT, random);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD greeting.
    result = VALUE #(
      ( `const DROPS = 11000; // and sand: they make the wind visible` )
      ( `const STARS = 2000; // one by one` )
      ( `const signs = { spots: null, kinds: null, total: 0, greeting: null, drops: null, stars: null };` )
      ( `` )
      ( `// how deep inside the stroke of a letter is every point?` )
      ( `function depthOf(pixels, size) {` )
      ( `  const black = (x, y) => pixels[(y * size + x) * 4] > 110;` )
      ( `  const deep = new Float32Array(size * size);` )
      ( `  for (let y = 12; y < size - 12; y++) {` )
      ( `    for (let x = 12; x < size - 12; x++) {` )
      ( `      if (!black(x, y)) continue;` )
      ( `      let nearest = 144;` )
      ( `      for (let j = -11; j < 12; j++) {` )
      ( `        for (let i = -11; i < 12; i++) {` )
      ( `          if (i * i + j * j < nearest && !black(x + i, y + j)) nearest = i * i + j * j;` )
      ( `        }` )
      ( `      }` )
      ( `      deep[y * size + x] = Math.sqrt(nearest);` )
      ( `    }` )
      ( `  }` )
      ( `  return deep;` )
      ( `}` )
      ( `` )
      ( `// The lights of a letter push each other apart until they stand evenly in the middle of its strokes.` )
      ( `function spread(lights, apart, solid) {` )
      ( `  const reach = apart * apart * 5;` )
      ( `  for (let turn = 0; turn < 90; turn++) {` )
      ( `    const step = 2.6 * (1 - turn / 100);` )
      ( `    for (const light of lights) {` )
      ( `      let x = 0;` )
      ( `      let y = 0;` )
      ( `      for (const other of lights) {` )
      ( `        const dx = light[0] - other[0];` )
      ( `        const dy = light[1] - other[1];` )
      ( `        const r = dx * dx + dy * dy;` )
      ( `        if (r <= 0 || r >= reach) continue;` )
      ( `        const force = (1 - Math.sqrt(r / 5) / apart) / Math.sqrt(r);` )
      ( `        x += dx * force;` )
      ( `        y += dy * force;` )
      ( `      }` )
      ( `      const [right, down] = [light[0] + x * step, light[1] + y * step];` )
      ( `      const sideways = solid(right, down) || solid(right, light[1]);` )
      ( `      if (solid(right, down) || (!sideways && solid(light[0], down))) light[1] = down;` )
      ( `      if (sideways) light[0] = right;` )
      ( `    }` )
      ( `  }` )
      ( `}` )
      ( `` )
      ( `function writeGreeting(random) {` )
      ( `  const size = 128;` )
      ( `  const edge = size * 1.5;` )
      ( `  const foot = size * 1.05;` )
      ( `  const apart = size / 23;` )
      ( `  const wide = ADVANCE / EM;` )
      ( `  const letters = new Map();` )
      ( `  const letter = (character) => {` )
      ( `    const { pen, write } = paper(edge, edge, size, { willReadFrequently: true });` )
      ( `    write(character, edge / 2, foot);` )
      ( `    const deep = depthOf(pen.getImageData(0, 0, edge, edge).data, edge);` )
      ( `    const sorted = deep.filter((x) => x > 0).sort();` )
      ( `    const most = sorted[Math.floor(sorted.length * 0.93)];` )
      ( `    const middle = Math.min(most - 1.6, most * 0.78);` )
      ( `    const solid = (x, y) => deep[Math.round(y) * edge + Math.round(x)] >= middle;` )
      ( `    const ground = [];` )
      ( `    for (let y = 1; y < edge - 1; y++)` )
      ( `      for (let x = 1; x < edge - 1; x++) if (solid(x, y)) ground.push([x, y]);` )
      ( `    const count = Math.round(ground.length / (apart * 2.9));` )
      ( `    const lights = Array.from({ length: count }, () => [...ground[Math.floor(random() * ground.length)]]);` )
      ( `    spread(lights, apart, solid);` )
      ( `    return lights.map(([x, y]) => [(x - edge / 2) / size, (foot - y) / size]);` )
      ( `  };` )
      ( `  const { name } = reel.greeting;` )
      ( `  return [...name].flatMap((character, i) => {` )
      ( `    if (character === ' ') return [];` )
      ( `    if (!letters.has(character)) letters.set(character, letter(character));` )
      ( `    const shift = (i - (name.length - 1) / 2) * wide;` )
      ( `    return letters.get(character).map(([x, y]) => [x + shift, y, (i + 0.5 + x) / name.length, random()]);` )
      ( `  });` )
      ( `}` )
      ( `` )
      ( `function makeSigns() {` )
      ( `  const random = dice(9);` )
      ( `  const scatter = (count) =>` )
      ( `    Array.from({ length: count }, () => [random(), random(), random(), random()]);` )
      ( `  const spots = [];` )
      ( `  const add = (some) => {` )
      ( `    const first = spots.length;` )
      ( `    spots.push(...some);` )
      ( `    return { first, count: some.length };` )
      ( `  };` )
      ( `  signs.greeting = add(writeGreeting(random));` )
      ( `  signs.drops = add(scatter(DROPS));` )
      ( `  signs.stars = add(scatter(STARS));` )
      ( `  signs.total = spots.length;` )
      ( `  signs.spots = new Float32Array(spots.flat());` )
      ( `  signs.kinds = new Uint8Array(` )
      ( `    spots.flatMap(() => [0, random() < 0.2 ? KEYWORD : NAME, 90, random() * 256]),` )
      ( `  );` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD graphics.
    result = VALUE #(
      ( `const ASPECT = 2; // picture format 2:1` )
      ( `const canvas = document.getElementById('film');` )
      ( `const gl = canvas.getContext('webgl2', {` )
      ( `  antialias: false,` )
      ( `  alpha: false,` )
      ( `  powerPreference: 'high-performance',` )
      ( `});` )
      ( `` )
      ( `// what every shader begins with: the numbers that both sides have to agree on` )
      ( `const preamble = () => {` )
      ( `  const { nx, ny, nz, cell } = reel.grid;` )
      ( `  const numbers = {` )
      ( `    WAVES: reel.waves.length,` )
      ( `    ROWS: text.page.rows.length,` )
      ( `    CUTS: text.page.cuts.length,` )
      ( `    GRID: ``vec3(${nx}., ${ny}., ${nz}.)``,` )
      ( `    CELL: cell.toFixed(3),` )
      ( `    LINES: TRAIN_LINES + '.',` )
      ( `    EM: EM.toFixed(3),` )
      ( `    LINE_HEIGHT: LINE_HEIGHT.toFixed(3),` )
      ( `    FIELD: FIELD + '.',` )
      ( `    STRIPS: STRIP.count + '.',` )
      ( `  };` )
      ( `  const lines = Object.entries(numbers).map(([name, value]) => ``#define ${name} ${value}``);` )
      ( `  return ['#version 300 es', ...lines, SHADERS.head, ''].join('\n');` )
      ( `};` )
      ( `` )
      ( `function compile(program, kind, code) {` )
      ( `  const shader = gl.createShader(kind);` )
      ( `  gl.shaderSource(shader, preamble() + code);` )
      ( `  gl.compileShader(shader);` )
      ( `  if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(shader));` )
      ( `  gl.attachShader(program, shader);` )
      ( `}` )
      ( `` )
      ( `// one function for every uniform, chosen by its type` )
      ( `function inputOf(place, type, unitNumber) {` )
      ( `  const put = {` )
      ( `    [gl.FLOAT]: 'uniform1fv',` )
      ( `    [gl.FLOAT_VEC2]: 'uniform2fv',` )
      ( `    [gl.FLOAT_VEC3]: 'uniform3fv',` )
      ( `    [gl.FLOAT_VEC4]: 'uniform4fv',` )
      ( `    [gl.INT]: 'uniform1iv',` )
      ( `  }[type];` )
      ( `  if (put) return (value) => gl[put](place, [value].flat(2));` )
      ( `  if (type === gl.FLOAT_MAT3) return (value) => gl.uniformMatrix3fv(place, false, value.flat());` )
      ( `  const target = type === gl.SAMPLER_3D ? gl.TEXTURE_3D : gl.TEXTURE_2D;` )
      ( `  gl.uniform1i(place, unitNumber);` )
      ( `  return (texture) => {` )
      ( `    gl.activeTexture(gl.TEXTURE0 + unitNumber);` )
      ( `    gl.bindTexture(target, texture);` )
      ( `  };` )
      ( `}` )
      ( `` )
      ( `function makeProgram(vertex, fragment, feedback) {` )
      ( `  const program = gl.createProgram();` )
      ( `  compile(program, gl.VERTEX_SHADER, vertex);` )
      ( `  compile(program, gl.FRAGMENT_SHADER, fragment);` )
      ( `  if (feedback) gl.transformFeedbackVaryings(program, feedback, gl.INTERLEAVED_ATTRIBS);` )
      ( `  gl.linkProgram(program);` )
      ( `  if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(program));` )
      ( `  gl.useProgram(program);` )
      ( `  const inputs = {};` )
      ( `  for (let i = 0; i < gl.getProgramParameter(program, gl.ACTIVE_UNIFORMS); i++) {` )
      ( `    const { name, type } = gl.getActiveUniform(program, i);` )
      ( `    inputs[name.replace('[0]', '')] = inputOf(gl.getUniformLocation(program, name), type, i);` )
      ( `  }` )
      ( `  return {` )
      ( `    use(values) {` )
      ( `      gl.useProgram(program);` )
      ( `      for (const [name, value] of Object.entries(values)) if (inputs[name]) inputs[name](value);` )
      ( `    },` )
      ( `  };` )
      ( `}` )
      ( `` )
      ( `function makeBuffer(data, usage = gl.STATIC_DRAW) {` )
      ( `  const buffer = gl.createBuffer();` )
      ( `  gl.bindBuffer(gl.ARRAY_BUFFER, buffer);` )
      ( `  gl.bufferData(gl.ARRAY_BUFFER, data, usage);` )
      ( `  gl.bindBuffer(gl.ARRAY_BUFFER, null);` )
      ( `  return buffer;` )
      ( `}` )
      ( `` )
      ( `// Every input has four values. "step" is 1 if a whole character shares them.` )
      ( `function makeInput(list, step = 0) {` )
      ( `  const input = gl.createVertexArray();` )
      ( `  gl.bindVertexArray(input);` )
      ( `  list.forEach(({ buffer, bytes, stride = 0, offset = 0 }, i) => {` )
      ( `    gl.bindBuffer(gl.ARRAY_BUFFER, buffer);` )
      ( `    gl.enableVertexAttribArray(i);` )
      ( `    if (bytes) gl.vertexAttribIPointer(i, 4, gl.UNSIGNED_BYTE, 0, 0);` )
      ( `    else gl.vertexAttribPointer(i, 4, gl.FLOAT, false, stride, offset);` )
      ( `    gl.vertexAttribDivisor(i, step);` )
      ( `  });` )
      ( `  gl.bindVertexArray(null);` )
      ( `  gl.bindBuffer(gl.ARRAY_BUFFER, null);` )
      ( `  return input;` )
      ( `}` )
      ( `` )
      ( `// Drivers want every texture to say how it is read. "deepest" is its smallest copy.` )
      ( `function makeTexture(` )
      ( `  target,` )
      ( `  fill,` )
      ( `  { min = gl.LINEAR, mag = gl.LINEAR, wrap = gl.CLAMP_TO_EDGE, deepest } = {},` )
      ( `) {` )
      ( `  const texture = gl.createTexture();` )
      ( `  gl.activeTexture(gl.TEXTURE0);` )
      ( `  gl.bindTexture(target, texture);` )
      ( `  fill(target);` )
      ( `  gl.texParameteri(target, gl.TEXTURE_MIN_FILTER, min);` )
      ( `  gl.texParameteri(target, gl.TEXTURE_MAG_FILTER, mag);` )
      ( `  gl.texParameteri(target, gl.TEXTURE_WRAP_S, wrap);` )
      ( `  gl.texParameteri(target, gl.TEXTURE_WRAP_T, wrap);` )
      ( `  if (target === gl.TEXTURE_3D) gl.texParameteri(target, gl.TEXTURE_WRAP_R, wrap);` )
      ( `  if (min === gl.LINEAR_MIPMAP_LINEAR) gl.generateMipmap(target);` )
      ( `  if (deepest) gl.texParameteri(target, gl.TEXTURE_MAX_LEVEL, deepest);` )
      ( `  return texture;` )
      ( `}` )
      ( `` )
      ( `// white letters on black need one colour only` )
      ( `const letterTexture = (picture, deepest) =>` )
      ( `  makeTexture(` )
      ( `    gl.TEXTURE_2D,` )
      ( `    (target) => gl.texImage2D(target, 0, gl.R8, gl.RED, gl.UNSIGNED_BYTE, picture),` )
      ( `    { min: gl.LINEAR_MIPMAP_LINEAR, deepest },` )
      ( `  );` ) ).
  ENDMETHOD.

  METHOD maps.
    result = VALUE #(
      ( `const MAP = 512;` )
      ( `` )
      ( `function drawClouds(random) {` )
      ( `  const layer = (cells) => ({ cells, grid: Float32Array.from({ length: cells * cells }, random) });` )
      ( `  const read = ({ cells, grid }, x, y) => {` )
      ( `    const i = Math.floor(x * cells);` )
      ( `    const j = Math.floor(y * cells);` )
      ( `    const u = smooth(x * cells - i);` )
      ( `    const row = (k) =>` )
      ( `      mix(grid[(k % cells) * cells + (i % cells)], grid[(k % cells) * cells + ((i + 1) % cells)], u);` )
      ( `    return mix(row(j), row(j + 1), smooth(y * cells - j));` )
      ( `  };` )
      ( `  const layers = [4, 6].map((first) => [0, 1, 2, 3, 4, 5].map((k) => layer(first << k)));` )
      ( `  const cloud = new Uint8Array(MAP * MAP * 4).fill(255);` )
      ( `  for (let o = 0; o < cloud.length; o += 4) {` )
      ( `    const x = ((o / 4) % MAP) / MAP;` )
      ( `    const y = Math.floor(o / 4 / MAP) / MAP;` )
      ( `    layers.forEach((some, colour) => {` )
      ( `      let sum = 0;` )
      ( `      let weight = 0.5;` )
      ( `      for (const one of some) {` )
      ( `        sum += weight * read(one, x, y);` )
      ( `        weight *= 0.52;` )
      ( `      }` )
      ( `      cloud[o + colour] = clamp(sum * 1.5 - 0.25) * 255;` )
      ( `    });` )
      ( `  }` )
      ( `  return cloud;` )
      ( `}` )
      ( `` )
      ( `function drawRipples(random) {` )
      ( `  const height = new Float32Array(MAP * MAP);` )
      ( `  const sine = Float32Array.from({ length: MAP }, (_, i) => Math.sin((i / MAP) * 2 * Math.PI));` )
      ( `  for (let wave = 0; wave < 42; wave++) {` )
      ( `    const length = 3 + 44 * random() ** 1.6;` )
      ( `    const way = random() * 2.2 - 1.1 + (random() < 0.3 ? 1.5 : 0);` )
      ( `    const right = Math.round(length * Math.sin(way));` )
      ( `    const down = Math.round(length * Math.cos(way));` )
      ( `    const phase = Math.floor(random() * MAP);` )
      ( `    for (let y = 0; y < MAP; y++) {` )
      ( `      for (let x = 0; x < MAP; x++) {` )
      ( `        height[y * MAP + x] += sine[(right * x + down * y + phase) & (MAP - 1)] / (2 + length);` )
      ( `      }` )
      ( `    }` )
      ( `  }` )
      ( `  const ripple = new Uint8Array(MAP * MAP * 4).fill(255);` )
      ( `  const at = (x, y) => height[(y & (MAP - 1)) * MAP + (x & (MAP - 1))];` )
      ( `  for (let y = 0; y < MAP; y++) {` )
      ( `    for (let x = 0; x < MAP; x++) {` )
      ( `      const o = (y * MAP + x) * 4;` )
      ( `      ripple[o] = clamp(0.5 + (at(x + 1, y) - at(x - 1, y)) * 0.75) * 255;` )
      ( `      ripple[o + 1] = clamp(0.5 + (at(x, y + 1) - at(x, y - 1)) * 0.75) * 255;` )
      ( `    }` )
      ( `  }` )
      ( `  return ripple;` )
      ( `}` )
      ( `` )
      ( `function mapTexture(data) {` )
      ( `  const sharp = gl.getExtension('EXT_texture_filter_anisotropic');` )
      ( `  const fill = (target) => {` )
      ( `    gl.texImage2D(target, 0, gl.RGBA8, MAP, MAP, 0, gl.RGBA, gl.UNSIGNED_BYTE, data);` )
      ( `    if (sharp) gl.texParameterf(target, sharp.TEXTURE_MAX_ANISOTROPY_EXT, 8);` )
      ( `  };` )
      ( `  return makeTexture(gl.TEXTURE_2D, fill, { min: gl.LINEAR_MIPMAP_LINEAR, wrap: gl.REPEAT });` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD set_up.
    result = VALUE #(
      ( `const pass = {};` )
      ( `const store = {};` )
      ( `const BYTES = 32; // for one light that has flown: where it is, where it was` )
      ( `` )
      ( `function setUpPrograms() {` )
      ( `  const flown = ['oNow', 'oThen'];` )
      ( `  pass.flight = makeProgram(SHADERS.flight, SHADERS.nothing, flown);` )
      ( `  pass.signs = makeProgram(SHADERS.signs, SHADERS.nothing, flown);` )
      ( `  pass.dots = makeProgram(SHADERS.dot_vertex, SHADERS.dot_fragment);` )
      ( `  pass.glyphs = makeProgram(SHADERS.glyph_vertex, SHADERS.glyph_fragment);` )
      ( `  pass.marks = makeProgram(SHADERS.marks_vertex, SHADERS.marks_fragment);` )
      ( `  pass.shrink = makeProgram(SHADERS.full_vertex, SHADERS.shrink_fragment);` )
      ( `  pass.grow = makeProgram(SHADERS.full_vertex, SHADERS.grow_fragment);` )
      ( `  pass.picture = makeProgram(SHADERS.full_vertex, SHADERS.picture);` )
      ( `}` )
      ( `` )
      ( `function setUpLights() {` )
      ( `  const kind = { buffer: makeBuffer(crowd.kind), bytes: true };` )
      ( `  const signKind = { buffer: makeBuffer(signs.kinds), bytes: true };` )
      ( `  const resting = [crowd.body, crowd.slot, crowd.train].map((data) => ({ buffer: makeBuffer(data) }));` )
      ( `  store.flown = makeBuffer(COUNT * BYTES, gl.DYNAMIC_COPY);` )
      ( `  store.written = makeBuffer(signs.total * BYTES, gl.DYNAMIC_COPY);` )
      ( `  store.marks = makeBuffer(96000, gl.DYNAMIC_DRAW);` )
      ( `  const both = (buffer) => [0, 16].map((offset) => ({ buffer, stride: BYTES, offset }));` )
      ( `  store.crowdInput = makeInput([...resting, kind]);` )
      ( `  store.signsInput = makeInput([{ buffer: makeBuffer(signs.spots) }]);` )
      ( `  store.asDots = makeInput([...both(store.flown), kind]);` )
      ( `  store.asGlyphs = makeInput([...both(store.flown), kind], 1);` )
      ( `  store.asSigns = makeInput([...both(store.written), signKind]);` )
      ( `  store.asMarks = makeInput(both(store.marks));` )
      ( `  store.feedback = gl.createTransformFeedback();` )
      ( `}` )
      ( `` )
      ( `function setUpTextures() {` )
      ( `  const { nx, ny, nz } = reel.grid;` )
      ( `  const points = new Float32Array(reel.path.points.flat());` )
      ( `  const format = gl.getExtension('OES_texture_float_linear') ? gl.RGBA32F : gl.RGBA16F;` )
      ( `  store.nodes = [0, 1, 2].map(() => new Float32Array(nx * ny * nz * 4));` )
      ( `  store.body = store.nodes.map(() =>` )
      ( `    makeTexture(gl.TEXTURE_3D, (target) => gl.texStorage3D(target, 1, format, nx, ny, nz)),` )
      ( `  );` )
      ( `  store.path = makeTexture(` )
      ( `    gl.TEXTURE_2D,` )
      ( `    (target) => gl.texImage2D(target, 0, gl.RGBA32F, points.length / 4, 1, 0, gl.RGBA, gl.FLOAT, points),` )
      ( `    { min: gl.NEAREST, mag: gl.NEAREST },` )
      ( `  );` )
      ( `  store.atlas = letterTexture(drawAtlas(), 5);` )
      ( `  store.names = letterTexture(drawNames(namesOfSigns()), 4);` )
      ( `  const random = dice(5);` )
      ( `  store.cloud = mapTexture(drawClouds(random));` )
      ( `  store.ripple = mapTexture(drawRipples(random));` )
      ( `}` )
      ( `` )
      ( `function setUp() {` )
      ( `  const float =` )
      ( `    gl.getExtension('EXT_color_buffer_float') || gl.getExtension('EXT_color_buffer_half_float');` )
      ( `  if (!float) throw new Error('This graphics card cannot draw into bright pictures');` )
      ( `  store.maxPoint = Math.min(300, gl.getParameter(gl.ALIASED_POINT_SIZE_RANGE)[1]);` )
      ( `  setUpPrograms();` )
      ( `  setUpLights();` )
      ( `  setUpTextures();` )
      ( `}` )
      ( `` )
      ( `// the pictures we draw into: lights, their reflection, and seven smaller ones for the air around them` )
      ( `let view = null;` )
      ( `function resize(width) {` )
      ( `  const w = Math.round(width / 2) * 2;` )
      ( `  const h = Math.round(w / ASPECT / 2) * 2;` )
      ( `  if (view && view.w === w) return;` )
      ( `  if (view) {` )
      ( `    for (const { texture, frame } of [view.lights, view.mirror, ...view.chain]) {` )
      ( `      gl.deleteTexture(texture);` )
      ( `      gl.deleteFramebuffer(frame);` )
      ( `    }` )
      ( `  }` )
      ( `  const target = (level) => {` )
      ( `    const [x, y] = [Math.max(2, w >> level), Math.max(2, h >> level)];` )
      ( `    const texture = makeTexture(gl.TEXTURE_2D, (kind) => gl.texStorage2D(kind, 1, gl.RGBA16F, x, y));` )
      ( `    const frame = gl.createFramebuffer();` )
      ( `    gl.bindFramebuffer(gl.FRAMEBUFFER, frame);` )
      ( `    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, texture, 0);` )
      ( `    return { texture, frame, w: x, h: y };` )
      ( `  };` )
      ( `  view = { w, h, lights: target(0), mirror: target(1), chain: [1, 2, 3, 4, 5, 6, 7].map(target) };` )
      ( `  canvas.width = w;` )
      ( `  canvas.height = h;` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD marks.
    result = VALUE #(
      ( `const CORNERS = [` )
      ( `  [0, 0],` )
      ( `  [1, 0],` )
      ( `  [0, 1],` )
      ( `  [0, 1],` )
      ( `  [1, 0],` )
      ( `  [1, 1],` )
      ( `];` )
      ( `const WIDE = ADVANCE / EM; // width of a letter` )
      ( `const SHEET = {` )
      ( `  half: STRIP.width / STRIP.size / 2,` )
      ( `  up: (0.76 * STRIP.height) / STRIP.size,` )
      ( `  tall: STRIP.height / STRIP.size,` )
      ( `};` )
      ( `` )
      ( `// a name, upright, facing the traveller` )
      ( `function sheet(list, eye, { row, x, y, z, em, cover, light }) {` )
      ( `  const angle = Math.atan2(x - eye[0], eye[2] - z) * 0.7;` )
      ( `  const half = SHEET.half * em;` )
      ( `  const [right, deep] = [Math.cos(angle), Math.sin(angle)];` )
      ( `  for (const [i, j] of CORNERS) {` )
      ( `    const s = (i * 2 - 1) * half;` )
      ( `    list.push(x + s * right, y + (SHEET.up - j * SHEET.tall) * em, z + s * deep, row, i, j, cover, light);` )
      ( `  }` )
      ( `  return { right, deep };` )
      ( `}` )
      ( `` )
      ( `// a sign like the old boards in railway stations: one letter after the other turns over` )
      ( `function board(list, eye, { row, x, y, z, em, cover, light }, { old, letters, since }) {` )
      ( `  const angle = Math.atan2(x - eye[0], eye[2] - z) * 0.7;` )
      ( `  const [right, deep] = [Math.cos(angle), Math.sin(angle)];` )
      ( `  const middle = 0.35;` )
      ( `  for (let c = 0; c < letters; c++) {` )
      ( `    const k = clamp((since - c * 0.075) / 0.36);` )
      ( `    const flat = Math.max(0.03, Math.abs(Math.cos(Math.PI * k)));` )
      ( `    for (const [i, j] of CORNERS) {` )
      ( `      const s = (c - letters / 2 + i) * WIDE;` )
      ( `      const up = middle + (SHEET.up - j * SHEET.tall - middle) * flat;` )
      ( `      const place = [x + s * em * right, y + up * em, z + s * em * deep];` )
      ( `      list.push(...place, k < 0.5 ? old : row, (s + SHEET.half) / (2 * SHEET.half), j, cover, light);` )
      ( `    }` )
      ( `  }` )
      ( `  return { right, deep };` )
      ( `}` )
      ( `` )
      ( `function post(list, x, z, height, cover) {` )
      ( `  for (const [i, j] of CORNERS) list.push(x, j ? height : 0, z, -1, i * 2 - 1, 0, cover, 0);` )
      ( `}` )
      ( `` )
      ( `function marksAt(t, camera) {` )
      ( `  const list = [];` )
      ( `  const { eye, way } = camera;` )
      ( `  const clear = (far) => Math.exp(-far / 700) * ease(330, 215, far) * (1 - ease(0.05, 0.5, camera.near));` )
      ( `  for (const [postX, postZ, height] of reel.posts) {` )
      ( `    const far = eye[2] - postZ + way[2];` )
      ( `    if (far > 4 && far < 330) post(list, postX - way[0], postZ - way[2], height, 0.8 * clear(far));` )
      ( `  }` )
      ( `  // while the swarm is parted, by itself or by the wind, the signs step back: from when, till when` )
      ( `  const parted = [` )
      ( `    [reel.part.from, reel.part.till - 1.4],` )
      ( `    [reel.lane.at + 0.6, reel.lane.at + 4.6],` )
      ( `  ];` )
      ( `  const calm = parted.reduce(` )
      ( `    (rest, [from, till]) =>` )
      ( `      rest * (1 - ease(from + 0.1, from + 1.3, t) * (1 - ease(till, till + 1.2, t))),` )
      ( `    1,` )
      ( `  );` )
      ( `  const flipping = reel.marks.filter((mark) => mark.flip);` )
      ( `  reel.marks.forEach((mark, row) => {` )
      ( `    const [x, z] = [mark.x - way[0], mark.z - way[2]];` )
      ( `    const far = eye[2] - z;` )
      ( `    if (far < 4 || far > 330) return;` )
      ( `    // dark in front of the evening glow, a little pale in front of the night: there the swarm shines on it` )
      ( `    const side = (x - eye[0]) / Math.hypot(x - eye[0], far);` )
      ( `    const red = camera.warm * Math.exp(-(((side + 0.34) / 0.62) ** 2));` )
      ( `    const seen = calm * clear(far) * ease(mark.lit - 5, mark.lit - 3, t) * ease(50, 112, far);` )
      ( `    const wave = ease(mark.lit, mark.lit + 0.8, t) * Math.exp(-Math.max(0, t - mark.lit - 0.8) * 0.35);` )
      ( `    const light = seen * (1 - ease(0.52, 0.74, red)) * (0.075 + 0.2 * red + 0.05 * wave);` )
      ( `    const em = reel.em;` )
      ( `    const name = { row, x, y: eye[1] + 2.4, z, em, cover: 0.9 * seen, light };` )
      ( `    const letters = mark.name.length;` )
      ( `    const old = reel.marks.length + flipping.indexOf(mark);` )
      ( `    const { right, deep } = mark.flip` )
      ( `      ? board(list, eye, name, { old, letters, since: t - mark.flip })` )
      ( `      : sheet(list, eye, name);` )
      ( `    for (const end of [-0.24, 0.24]) {` )
      ( `      const s = end * letters * em;` )
      ( `      post(list, x + s * right, z + s * deep, name.y - 0.1 * em, 0.8 * seen);` )
      ( `    }` )
      ( `  });` )
      ( `  return new Float32Array(list);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD draw.
    result = VALUE #(
      ( `const SHOW = 19000; // lights at a distance of 150 metres` )
      ( `const LOUD = { crowd: 5, greeting: 30, drops: 22, stars: 105 };` )
      ( `const IRIS = 0.13;` )
      ( `let portion = 1; // of the lights that are drawn: on slow machines fewer, but brighter` )
      ( `` )
      ( `function momentAt(t, change) {` )
      ( `  const camera = change(rowAt(t));` )
      ( `  const film = [t, t - mix(1 / 50, 1 / 170, camera.near)];` )
      ( `  const rows = [camera, change(rowAt(film[1]))];` )
      ( `  const middle = [` )
      ( `    [0, 0, 0],` )
      ( `    [0, 0, 0],` )
      ( `  ];` )
      ( `  bodyAt(film[0], store.nodes[0], middle[0], store.nodes[2]);` )
      ( `  bodyAt(film[1], store.nodes[1], middle[1]);` )
      ( `  const zoom = (0.5 * view.h) / Math.tan((camera.angle * Math.PI) / 360);` )
      ( `  // from afar the front row is enough; the closest light we could meet decides how many we need` )
      ( `  const distance = Math.hypot(...middle[0].map((x, i) => x - camera.eye[i]));` )
      ( `  const close = Math.max(4, distance - 62);` )
      ( `  const show = SHOW * portion;` )
      ( `  const most = Math.min(COUNT * portion, 1.1 * show * ((EM * zoom) / close / 1.5) ** 3.05);` )
      ( `  const count = Math.floor(camera.near > 0.02 ? COUNT * portion : Math.max(FRONT * portion, most));` )
      ( `  return { t, film, rows, camera, middle, zoom, show, count };` )
      ( `}` )
      ( `` )
      ( `// lets the graphics card compute and keeps the result` )
      ( `function move(input, target, { first, count }) {` )
      ( `  gl.bindVertexArray(input);` )
      ( `  gl.enable(gl.RASTERIZER_DISCARD);` )
      ( `  gl.bindTransformFeedback(gl.TRANSFORM_FEEDBACK, store.feedback);` )
      ( `  gl.bindBufferRange(gl.TRANSFORM_FEEDBACK_BUFFER, 0, target, first * BYTES, count * BYTES);` )
      ( `  gl.beginTransformFeedback(gl.POINTS);` )
      ( `  gl.drawArrays(gl.POINTS, first, count);` )
      ( `  gl.endTransformFeedback();` )
      ( `  gl.bindBufferBase(gl.TRANSFORM_FEEDBACK_BUFFER, 0, null);` )
      ( `  gl.bindTransformFeedback(gl.TRANSFORM_FEEDBACK, null);` )
      ( `  gl.disable(gl.RASTERIZER_DISCARD);` )
      ( `  gl.bindVertexArray(null);` )
      ( `}` )
      ( `` )
      ( `function moveCrowd({ film, rows, camera, middle, count }) {` )
      ( `  const { nx, ny, nz } = reel.grid;` )
      ( `  const [uBody0, uBody1, uBank] = store.body;` )
      ( `  const span = ({ from, till }) => [from, till];` )
      ( `  const { land, leave } = reel.times;` )
      ( `  const { rows: uRow, cuts: uCut, light: uRun } = text.page;` )
      ( `  gl.activeTexture(gl.TEXTURE0);` )
      ( `  store.body.forEach((texture, i) => {` )
      ( `    gl.bindTexture(gl.TEXTURE_3D, texture);` )
      ( `    gl.texSubImage3D(gl.TEXTURE_3D, 0, 0, 0, 0, nx, ny, nz, gl.RGBA, gl.FLOAT, store.nodes[i]);` )
      ( `  });` )
      ( `  pass.flight.use({` )
      ( `    uBody0,` )
      ( `    uBody1,` )
      ( `    uBank,` )
      ( `    uPath: store.path,` )
      ( `    uPathSeconds: reel.path.seconds,` )
      ( `    uFilm: film,` )
      ( `    uTau: rows.map((row) => row.tau),` )
      ( `    uRoom: rows.map((row) => row.room),` )
      ( `    uTrain: rows.map((row) => row.train),` )
      ( `    uHeart: rows.map((row) => row.heart),` )
      ( `    uMiddle: middle,` )
      ( `    uDim: camera.dim,` )
      ( `    uGust: camera.gust,` )
      ( `    uEye: camera.eye,` )
      ( `    uUp: camera.up,` )
      ( `    uAside: camera.right,` )
      ( `    uHeartPlace: reel.heart,` )
      ( `    uPage: reel.page,` )
      ( `    uLand: [land, 2, leave],` )
      ( `    uRow,` )
      ( `    uCut,` )
      ( `    uRun,` )
      ( `    uWave: reel.waves.map((wave) => [...wave.from, wave.at]),` )
      ( `    uForce: reel.waves.map((wave) => [wave.speed, wave.power]),` )
      ( `    uScouts: [reel.scouts.at, reel.scouts.long],` )
      ( `    uPart: [...span(reel.part), reel.part.wide],` )
      ( `    uLane: [reel.lane.at, reel.lane.speed, reel.lane.wide],` )
      ( `    uGuard: span(reel.guard),` )
      ( `    uSteps: span(reel.steps),` )
      ( `    uTiles: span(reel.tiles),` )
      ( `    uCopy: span(reel.copy),` )
      ( `    uBraid: span(reel.braid),` )
      ( `  });` )
      ( `  move(store.crowdInput, store.flown, { first: 0, count });` )
      ( `}` )
      ( `` )
      ( `// the greeting, what flies in the wind, and the stars` )
      ( `function moveSigns({ t, film, rows, camera }) {` )
      ( `  const moved = [];` )
      ( `  const fly = (group, loud, values) => {` )
      ( `    pass.signs.use(values);` )
      ( `    move(store.signsInput, store.written, group);` )
      ( `    moved.push({ ...group, loud });` )
      ( `  };` )
      ( `  const uDrift = rows.map((row) => row.drift);` )
      ( `  pass.signs.use({ uFilm: film, uDrift, uGust: camera.gust, uEye: camera.eye, uHorizon: reel.horizon });` )
      ( `  for (const { at, em, place, right } of reel.names) {` )
      ( `    const values = { uSort: 0, uAt: at, uEm: em, uPlace: place, uRight: right };` )
      ( `    if (t >= at) fly(signs.greeting, LOUD.greeting, values);` )
      ( `  }` )
      ( `  if (camera.gust > 0.01) fly(signs.drops, LOUD.drops, { uSort: 1 });` )
      ( `  if (t > reel.stars.at)` )
      ( `    fly(signs.stars, LOUD.stars, { uSort: 2, uAt: reel.stars.at, uEm: reel.stars.long });` )
      ( `  return moved;` )
      ( `}` )
      ( `` )
      ( `// names, posts and lights: once straight, once mirrored in the water` )
      ( `function drawLights(moment, moved) {` )
      ( `  const { t, rows, camera, zoom, show, count } = moment;` )
      ( `  const { w, h } = view;` )
      ( `  const marks = marksAt(t, camera);` )
      ( `  gl.bindBuffer(gl.ARRAY_BUFFER, store.marks);` )
      ( `  gl.bufferSubData(gl.ARRAY_BUFFER, 0, marks);` )
      ( `  gl.bindBuffer(gl.ARRAY_BUFFER, null);` )
      ( `  gl.enable(gl.BLEND);` )
      ( `  gl.blendFunc(gl.ONE, gl.ONE);` )
      ( `  gl.clearColor(0, 0, 0, 0);` )
      ( `  [view.lights, view.mirror].forEach((target, uMirror) => {` )
      ( `    gl.bindFramebuffer(gl.FRAMEBUFFER, target.frame);` )
      ( `    gl.viewport(0, 0, target.w, target.h);` )
      ( `    gl.clear(gl.COLOR_BUFFER_BIT);` )
      ( `    if (uMirror && camera.near > 0.9) return;` )
      ( `    const scale = target.w / w;` )
      ( `    const lens = {` )
      ( `      uEye: camera.eye,` )
      ( `      uView: camera.view,` )
      ( `      uEyeThen: rows[1].eye,` )
      ( `      uViewThen: rows[1].view,` )
      ( `      uMirror,` )
      ( `      uSize: [w * scale, h * scale],` )
      ( `      uZoom: zoom * scale,` )
      ( `      uFocus: camera.focus,` )
      ( `      uIris: IRIS,` )
      ( `      uPage: reel.page,` )
      ( `      uHeart: camera.heart,` )
      ( `      uLoud: (LOUD.crowd * camera.loud) / portion ** 0.8,` )
      ( `    };` )
      ( `    if (marks.length) {` )
      ( `      pass.marks.use({ ...lens, uNames: store.names });` )
      ( `      gl.bindVertexArray(store.asMarks);` )
      ( `      gl.drawArrays(gl.TRIANGLES, 0, marks.length / 8);` )
      ( `    }` )
      ( `    const uFine = Math.max(0.8, h / 960) * (uMirror ? 0.9 : 1);` )
      ( `    pass.dots.use({ ...lens, uFine, uMaxPoint: store.maxPoint, uShow: show * (1920 / target.w) ** 3.05 });` )
      ( `    gl.bindVertexArray(store.asDots);` )
      ( `    gl.drawArrays(gl.POINTS, 0, count);` )
      ( `    gl.bindVertexArray(store.asSigns);` )
      ( `    for (const { first, count: some, loud } of moved) {` )
      ( `      pass.dots.use({ uShow: 1e12, uLoud: loud });` )
      ( `      gl.drawArrays(gl.POINTS, first, some);` )
      ( `    }` )
      ( `    if (uMirror || camera.near < 0.02) return;` )
      ( `    pass.glyphs.use({ ...lens, uFilmTime: t, uAtlas: store.atlas });` )
      ( `    gl.bindVertexArray(store.asGlyphs);` )
      ( `    gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 4, count);` )
      ( `  });` )
      ( `  gl.disable(gl.BLEND);` )
      ( `  gl.bindVertexArray(null);` )
      ( `}` )
      ( `` )
      ( `// the air around the lights: smaller and smaller, then back, each step adds the wider one` )
      ( `function drawAir() {` )
      ( `  const pour = (program, from, to, values) => {` )
      ( `    gl.bindFramebuffer(gl.FRAMEBUFFER, to.frame);` )
      ( `    gl.viewport(0, 0, to.w, to.h);` )
      ( `    program.use({ uIn: from.texture, uStep: [1 / from.w, 1 / from.h], ...values });` )
      ( `    gl.drawArrays(gl.TRIANGLES, 0, 3);` )
      ( `  };` )
      ( `  const { chain } = view;` )
      ( `  chain.forEach((to, i) => pour(pass.shrink, i ? chain[i - 1] : view.lights, to));` )
      ( `  gl.enable(gl.BLEND);` )
      ( `  const keep = [0, 0.1, 0.16, 0.3, 0.42, 0.55, 0.62];` )
      ( `  const last = chain.length - 1;` )
      ( `  for (let i = last; i > 0; i--) {` )
      ( `    gl.blendColor(keep[i - 1], keep[i - 1], keep[i - 1], 1);` )
      ( `    gl.blendFunc(gl.ONE, gl.CONSTANT_COLOR);` )
      ( `    pour(pass.grow, chain[i], chain[i - 1], { uPart: i === last ? keep[i] : 1 });` )
      ( `  }` )
      ( `  gl.disable(gl.BLEND);` )
      ( `}` )
      ( `` )
      ( `function develop({ t, rows, camera, zoom }) {` )
      ( `  const { w, h, lights, mirror, chain } = view;` )
      ( `  const [here, before] = rows.map((row) => row.way);` )
      ( `  gl.bindFramebuffer(gl.FRAMEBUFFER, null);` )
      ( `  gl.viewport(0, 0, w, h);` )
      ( `  pass.picture.use({` )
      ( `    uLights: lights.texture,` )
      ( `    uGlow: chain[0].texture,` )
      ( `    uMirrorTex: mirror.texture,` )
      ( `    uCloud: store.cloud,` )
      ( `    uRipple: store.ripple,` )
      ( `    uSize: [w, h],` )
      ( `    uZoom: zoom,` )
      ( `    uEye: camera.eye,` )
      ( `    uView: camera.view,` )
      ( `    uFilmTime: t,` )
      ( `    uBlur: (IRIS / camera.focus) * 2.2,` )
      ( `    uDusk: camera.dusk,` )
      ( `    uWarm: camera.warm,` )
      ( `    uFade: camera.fade,` )
      ( `    uDrift: camera.drift,` )
      ( `    uGust: camera.gust,` )
      ( `    uGlowPart: camera.glow,` )
      ( `    uSeed: Math.floor(t * 24) % 97,` )
      ( `    uWay: [here[0], here[2]],` )
      ( `    uMove: [here[0] - before[0], here[2] - before[2]],` )
      ( `  });` )
      ( `  gl.drawArrays(gl.TRIANGLES, 0, 3);` )
      ( `}` )
      ( `` )
      ( `function draw(t, change = (row) => row) {` )
      ( `  const moment = momentAt(t, change);` )
      ( `  gl.disable(gl.DEPTH_TEST);` )
      ( `  moveCrowd(moment);` )
      ( `  drawLights(moment, moveSigns(moment));` )
      ( `  drawAir();` )
      ( `  develop(moment);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD studio.
    result = VALUE #(
      ( `const RATE = 44100; // samples per second` )
      ( `const SEAM = 0.02; // seconds in which one section fades into the next` )
      ( `const ECHO = { seconds: 4.5, level: 0.55 };` )
      ( `const hertz = (note) => 440 * 2 ** ((note - 69) / 12);` )
      ( `` )
      ( `// a few shortcuts for one audio context` )
      ( `function toolsFor(context) {` )
      ( `  const gain = (value, to) => {` )
      ( `    const node = context.createGain();` )
      ( `    node.gain.value = value;` )
      ( `    if (to) node.connect(to);` )
      ( `    return node;` )
      ( `  };` )
      ( `  const pan = (value, to) => {` )
      ( `    const node = context.createStereoPanner();` )
      ( `    node.pan.value = value;` )
      ( `    node.connect(to);` )
      ( `    return node;` )
      ( `  };` )
      ( `  // always stereo: a filter that changes its number of channels in the middle of a note clicks` )
      ( `  const filter = (type, frequency, q, to) => {` )
      ( `    const node = context.createBiquadFilter();` )
      ( `    Object.assign(node, { channelCount: 2, channelCountMode: 'explicit', type });` )
      ( `    node.frequency.value = frequency;` )
      ( `    node.Q.value = q;` )
      ( `    if (to) node.connect(to);` )
      ( `    return node;` )
      ( `  };` )
      ( `  const line = (param, keys) => {` )
      ( `    param.setValueAtTime(keys[0][1], keys[0][0]);` )
      ( `    for (const [t, value] of keys.slice(1)) param.linearRampToValueAtTime(value, t);` )
      ( `  };` )
      ( `  const tone = (frequency, to) => {` )
      ( `    const node = context.createOscillator();` )
      ( `    node.frequency.value = frequency;` )
      ( `    node.connect(to);` )
      ( `    return node;` )
      ( `  };` )
      ( `  const loop = (buffer, to, rate = 1, begin = 0) => {` )
      ( `    const node = context.createBufferSource();` )
      ( `    const end = buffer.duration - 0.5;` )
      ( `    Object.assign(node, { buffer, loop: true, loopEnd: end });` )
      ( `    node.playbackRate.value = rate;` )
      ( `    node.connect(to);` )
      ( `    node.start(0, (begin * rate) % end);` )
      ( `  };` )
      ( `  const play = (buffer, to, at = 0, from = 0) => {` )
      ( `    const node = context.createBufferSource();` )
      ( `    node.buffer = buffer;` )
      ( `    node.connect(to);` )
      ( `    node.start(at, from);` )
      ( `  };` )
      ( `  // the last step for everything: hold the loud parts together` )
      ( `  const glue = () => {` )
      ( `    const node = context.createDynamicsCompressor();` )
      ( `    const values = { threshold: -16, ratio: 2.2, attack: 0.03, release: 0.4, knee: 12 };` )
      ( `    for (const [name, value] of Object.entries(values)) node[name].value = value;` )
      ( `    node.connect(context.destination);` )
      ( `    return node;` )
      ( `  };` )
      ( `  return { context, out: context.destination, gain, pan, filter, line, tone, loop, play, glue };` )
      ( `}` )
      ( `` )
      ( `const offline = (channels, seconds) => new OfflineAudioContext(channels, Math.ceil(seconds * RATE), RATE);` )
      ( `const newBuffer = (seconds) =>` )
      ( `  new AudioBuffer({ numberOfChannels: 2, length: Math.ceil(seconds * RATE), sampleRate: RATE });` )
      ( `` )
      ( `function makeNoise(seconds, random, step) {` )
      ( `  const buffer = newBuffer(seconds);` )
      ( `  const seam = RATE / 2;` )
      ( `  for (const channel of [0, 1]) {` )
      ( `    const data = buffer.getChannelData(channel);` )
      ( `    const next = step();` )
      ( `    for (let i = 0; i < data.length; i++) data[i] = next(random() * 2 - 1);` )
      ( `    // a loop without a seam` )
      ( `    for (let i = 0; i < seam; i++) {` )
      ( `      const k = i / seam;` )
      ( `      data[i] = data[i] * Math.sqrt(k) + data[data.length - seam + i] * Math.sqrt(1 - k);` )
      ( `    }` )
      ( `  }` )
      ( `  return buffer;` )
      ( `}` )
      ( `const brown = () => {` )
      ( `  let y = 0;` )
      ( `  return (white) => 3.2 * (y += (white - y) / 51);` )
      ( `};` )
      ( `const pink = () => {` )
      ( `  let y = 0;` )
      ( `  return (white) => 0.45 * white + 1.6 * (y = 0.92 * y + 0.08 * white);` )
      ( `};` )
      ( `` )
      ( `// the room: a wide, dark evening` )
      ( `function makeRoom(random) {` )
      ( `  const room = newBuffer(ECHO.seconds);` )
      ( `  for (const channel of [0, 1]) {` )
      ( `    const data = room.getChannelData(channel);` )
      ( `    let y = 0;` )
      ( `    for (let i = 0; i < data.length; i++) {` )
      ( `      const t = i / RATE;` )
      ( `      y += (0.75 * Math.exp(-t * 1.1) + 0.05) * (random() * 2 - 1 - y);` )
      ( `      data[i] = y * Math.exp(-t * 1.25) * Math.min(1, t * 60, (ECHO.seconds - t) * 2);` )
      ( `    }` )
      ( `  }` )
      ( `  return room;` )
      ( `}` )
      ( `function echo({ context, filter }, room, to) {` )
      ( `  const node = context.createConvolver();` )
      ( `  node.buffer = room;` )
      ( `  node.connect(filter('highpass', 130, 0.5, to));` )
      ( `  return node;` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD music.
    result = VALUE #(
      ( `// Channels 0 and 1 are heard directly, 2 and 3 go into the room first.` )
      ( `function makeStudio() {` )
      ( `  const random = dice(41);` )
      ( `  const noise = { brown: makeNoise(11, random, brown), pink: makeNoise(9, random, pink) };` )
      ( `  const tools = toolsFor(offline(4, reel.length));` )
      ( `  const merger = tools.context.createChannelMerger(4);` )
      ( `  merger.connect(tools.out);` )
      ( `  const [dry, wet] = [0, 2].map((first) => {` )
      ( `    const both = Object.assign(tools.gain(1), { channelCount: 2, channelCountMode: 'explicit' });` )
      ( `    const splitter = tools.context.createChannelSplitter(2);` )
      ( `    both.connect(splitter);` )
      ( `    for (const channel of [0, 1]) splitter.connect(merger, channel, first + channel);` )
      ( `    return both;` )
      ( `  });` )
      ( `  // Many short pieces at the same time are much faster than one long one: every chord and` )
      ( `  // every group of notes is computed on its own and then laid on the time line.` )
      ( `  const pieces = [];` )
      ( `  const piece = (from, till, groups, build) => {` )
      ( `    const some = toolsFor(offline(2, Math.min(till, reel.length) - from));` )
      ( `    build(some);` )
      ( `    pieces.push(` )
      ( `      some.context.startRendering().then((buffer) => {` )
      ( `        for (const group of groups) tools.play(buffer, group, from);` )
      ( `      }),` )
      ( `    );` )
      ( `  };` )
      ( `  return { ...tools, random, noise, dry, wet, pieces, piece };` )
      ( `}` )
      ( `` )
      ( `function wind({ random, noise, dry, piece }) {` )
      ( `  piece(0, reel.length, [dry], ({ out, gain, filter, line, loop }) => {` )
      ( `    const level = gain(0, out);` )
      ( `    const low = filter('lowpass', 420, 0.4, level);` )
      ( `    const gust = filter('bandpass', 620, 1.4, gain(0.16, level));` )
      ( `    line(level.gain, reel.music.wind);` )
      ( `    loop(noise.brown, low);` )
      ( `    loop(noise.brown, gust, 0.71);` )
      ( `    for (let t = 3; t < reel.length + 3; t += 3.5) {` )
      ( `      low.frequency.linearRampToValueAtTime(300 + 320 * random(), t);` )
      ( `      gust.frequency.linearRampToValueAtTime(420 + 520 * random(), t);` )
      ( `    }` )
      ( `  });` )
      ( `}` )
      ( `` )
      ( `// every note is three slightly detuned voices` )
      ( `function strings({ random, dry, wet, piece, gain }) {` )
      ( `  const group = gain(0.155, dry);` )
      ( `  const parts = Float32Array.from({ length: 14 }, (_, i) => (i ? (i % 2 ? 1 : 0.7) / i ** 1.35 : 0));` )
      ( `  group.connect(gain(0.8, wet));` )
      ( `  for (const [start, till, loud, dark, bright, rise, fall, notes] of reel.music.chords) {` )
      ( `    const end = till - start;` )
      ( `    piece(start, till + fall + 0.1, [group], ({ context, out, gain, pan, filter, line, tone }) => {` )
      ( `      const wave = context.createPeriodicWave(new Float32Array(14), parts);` )
      ( `      notes.forEach((note, i) => {` )
      ( `        const envelope = gain(0, pan((i / Math.max(1, notes.length - 1) - 0.5) * 0.9, out));` )
      ( `        const soft = filter('lowpass', dark, 0.3, envelope);` )
      ( `        const voices = gain(0.33, soft);` )
      ( `        const sway = gain(3.2);` )
      ( `        const level = loud * (note < 48 ? 1.15 : note > 70 ? 0.5 : 0.8);` )
      ( `        line(envelope.gain, [` )
      ( `          [0, 0],` )
      ( `          [rise, level],` )
      ( `          [Math.max(rise + 0.1, end - 0.5), level * 0.9],` )
      ( `          [end + fall, 0],` )
      ( `        ]);` )
      ( `        line(soft.frequency, [` )
      ( `          [0, dark * 0.7],` )
      ( `          [end / 2, bright],` )
      ( `          [end + fall, dark * 0.6],` )
      ( `        ]);` )
      ( `        tone(4.3 + random(), sway).start();` )
      ( `        for (const cents of [-7, 1, 8]) {` )
      ( `          const voice = tone(hertz(note), voices);` )
      ( `          voice.setPeriodicWave(wave);` )
      ( `          voice.detune.value = cents + random() * 3;` )
      ( `          sway.connect(voice.detune);` )
      ( `          voice.start();` )
      ( `        }` )
      ( `      });` )
      ( `    });` )
      ( `  }` )
      ( `}` )
      ( `` )
      ( `// one note of a felt piano: eight strings and the thud of the hammer` )
      ( `function strike({ gain, pan, filter, tone, context }, { random, noise }, to, t, note, force, place) {` )
      ( `  const soft = filter('lowpass', 700 + 2600 * force, 0.2, pan(place, to));` )
      ( `  for (let k = 1; k <= 8; k++) {` )
      ( `    const frequency = hertz(note) * k * Math.sqrt(1 + 0.00035 * k * k);` )
      ( `    if (frequency > 9000) break;` )
      ( `    const level = gain(0, soft);` )
      ( `    const loud = (force * 0.42) / k ** 1.55;` )
      ( `    const fade = clamp(5.2 - (note - 50) * 0.05, 1.6, 6) / (1 + 0.42 * (k - 1));` )
      ( `    level.gain.setValueAtTime(0, t);` )
      ( `    level.gain.linearRampToValueAtTime(loud, t + 0.006 + 0.002 * k);` )
      ( `    level.gain.setTargetAtTime(loud * 0.42, t + 0.02, 0.16);` )
      ( `    level.gain.setTargetAtTime(0, t + 0.3, fade / 3);` )
      ( `    const voice = tone(frequency, level);` )
      ( `    voice.start(t);` )
      ( `    voice.stop(t + fade * 2 + 0.5);` )
      ( `  }` )
      ( `  const thud = context.createBufferSource();` )
      ( `  const level = gain(0, filter('lowpass', 380, 0.5, soft));` )
      ( `  thud.buffer = noise.brown;` )
      ( `  thud.connect(level);` )
      ( `  level.gain.setValueAtTime(force * 0.5, t);` )
      ( `  level.gain.setTargetAtTime(0, t + 0.004, 0.022);` )
      ( `  thud.start(t, random() * 5, 0.2);` )
      ( `}` )
      ( `` )
      ( `function piano(studio) {` )
      ( `  const { dry, wet, piece, gain } = studio;` )
      ( `  const group = gain(0.5, dry);` )
      ( `  group.connect(gain(0.9, wet));` )
      ( `  const score = [...reel.music.piano].sort((a, b) => a[0] - b[0]);` )
      ( `  for (let i = 0; i < score.length; i += 5) {` )
      ( `    const some = score.slice(i, i + 5);` )
      ( `    const from = some[0][0] - 0.1;` )
      ( `    piece(from, some.at(-1)[0] + 9, [group], (tools) => {` )
      ( `      for (const [t, ...note] of some) strike(tools, studio, tools.out, t - from, ...note);` )
      ( `    });` )
      ( `  }` )
      ( `}` )
      ( `` )
      ( `// letters touching down: hardly there, like cooling glass` )
      ( `function glass({ random, dry, wet, piece, gain }) {` )
      ( `  const group = gain(0.5, dry);` )
      ( `  const scale = [86, 88, 90, 93, 95, 98, 100, 102, 105];` )
      ( `  group.connect(gain(1.4, wet));` )
      ( `  for (const [from, till, count, loud] of reel.music.chimes) {` )
      ( `    const times = Array.from({ length: count }, () => mix(from, till, clamp(0.5 + 0.21 * random.bell())));` )
      ( `    piece(from - 0.2, till + 0.6, [group], ({ out, gain, pan, tone }) => {` )
      ( `      for (const time of times) {` )
      ( `        const t = Math.max(0, time - from + 0.2);` )
      ( `        const level = gain(0, pan(random() * 1.6 - 0.8, out));` )
      ( `        const note = scale[Math.floor(random() * scale.length)];` )
      ( `        const voice = tone(hertz(note) * (1 + 0.004 * random()), level);` )
      ( `        level.gain.setValueAtTime(0, t);` )
      ( `        level.gain.linearRampToValueAtTime(loud * (0.3 + 0.7 * random()), t + 0.002);` )
      ( `        level.gain.setTargetAtTime(0, t + 0.003, 0.02 + 0.05 * random());` )
      ( `        voice.start(t);` )
      ( `        voice.stop(t + 0.5);` )
      ( `      }` )
      ( `    });` )
      ( `  }` )
      ( `}` )
      ( `` )
      ( `// moments with weight` )
      ( `function booms({ dry, piece }) {` )
      ( `  for (const [at, loud, from, to, long] of reel.music.booms) {` )
      ( `    piece(at, at + long * 2, [dry], ({ out, gain, tone }) => {` )
      ( `      for (const [k, part] of [` )
      ( `        [1, 1],` )
      ( `        [2, 0.42],` )
      ( `        [3, 0.2],` )
      ( `      ]) {` )
      ( `        const level = gain(0, out);` )
      ( `        const voice = tone(from * k, level);` )
      ( `        voice.frequency.setValueAtTime(from * k, 0);` )
      ( `        voice.frequency.exponentialRampToValueAtTime(to * k, long * 0.4);` )
      ( `        level.gain.setValueAtTime(0, 0);` )
      ( `        level.gain.linearRampToValueAtTime(loud * part, 0.03);` )
      ( `        level.gain.setTargetAtTime(0, 0.05, long / 3.5 / k);` )
      ( `        voice.start();` )
      ( `      }` )
      ( `    });` )
      ( `  }` )
      ( `}` )
      ( `` )
      ( `// air that is drawn in` )
      ( `function sweeps({ noise, dry, wet, piece, gain }) {` )
      ( `  const groups = [dry, gain(0.5, wet)];` )
      ( `  for (const [from, peak, till, loud, bright] of reel.music.sweeps) {` )
      ( `    const long = Math.min(till, reel.length) - from;` )
      ( `    piece(from, till, groups, ({ out, gain, filter, line, loop }) => {` )
      ( `      const level = gain(0, out);` )
      ( `      const band = filter('bandpass', 300, 0.7, level);` )
      ( `      loop(noise.pink, band, 0.8);` )
      ( `      line(level.gain, [` )
      ( `        [0, 0],` )
      ( `        [peak - from, loud],` )
      ( `        [long, 0],` )
      ( `      ]);` )
      ( `      line(band.frequency, [` )
      ( `        [0, 260],` )
      ( `        [peak - from, bright],` )
      ( `        [long, bright * 0.25],` )
      ( `      ]);` )
      ( `    });` )
      ( `  }` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD sound.
    result = VALUE #(
      ( `const sound = { music: null, noise: null, room: null, level: 1, sections: [] };` )
      ( `` )
      ( `// The echo is the slowest part, so four threads share the film.` )
      ( `async function addEcho(sum) {` )
      ( `  const long = reel.length / 4;` )
      ( `  const parts = [0, 1, 2, 3].map((part) => {` )
      ( `    const tools = toolsFor(offline(2, long + ECHO.seconds));` )
      ( `    const from = Math.floor(part * long * RATE);` )
      ( `    const some = newBuffer(long);` )
      ( `    for (const k of [0, 1])` )
      ( `      some.copyToChannel(sum.getChannelData(2 + k).subarray(from, from + some.length), k);` )
      ( `    tools.play(some, echo(tools, sound.room, tools.out));` )
      ( `    return tools.context.startRendering();` )
      ( `  });` )
      ( `  const { context, out, gain, play } = toolsFor(offline(2, reel.length));` )
      ( `  const direct = newBuffer(reel.length);` )
      ( `  for (const k of [0, 1]) direct.copyToChannel(sum.getChannelData(k), k);` )
      ( `  play(direct, out);` )
      ( `  const wet = gain(ECHO.level, out);` )
      ( `  (await Promise.all(parts)).forEach((part, i) => play(part, wet, i * long));` )
      ( `  return context.startRendering();` )
      ( `}` )
      ( `` )
      ( `async function makeMusic() {` )
      ( `  const studio = makeStudio();` )
      ( `  for (const instrument of [wind, strings, piano, glass, booms, sweeps]) instrument(studio);` )
      ( `  await Promise.all(studio.pieces);` )
      ( `  const sum = await studio.context.startRendering();` )
      ( `  sound.noise = studio.noise.pink;` )
      ( `  sound.room = makeRoom(studio.random);` )
      ( `  sound.music = await addEcho(sum);` )
      ( `  // The loudest moment decides the level of the whole film. The wings come later and need a little room.` )
      ( `  const { context, play, glue } = toolsFor(offline(2, reel.length));` )
      ( `  play(sound.music, glue());` )
      ( `  const whole = await context.startRendering();` )
      ( `  let peak = 0;` )
      ( `  for (const k of [0, 1]) for (const x of whole.getChannelData(k)) peak = Math.max(peak, Math.abs(x));` )
      ( `  sound.level = 0.82 / peak;` )
      ( `}` )
      ( `` )
      ( `// Hundreds of thousands of wings: frequency, sharpness, loudness, beat, colour of the noise` )
      ( `const WINGS = [` )
      ( `  [520, 0.8, 0.5, 8.3, 0.9],` )
      ( `  [1350, 0.9, 0.3, 11.1, 1],` )
      ( `  [3100, 0.8, 0.115, 13.7, 1.2],` )
      ( `];` )
      ( `` )
      ( `function wings({ context, gain, pan, filter, line, tone, loop }, groups, from, till) {` )
      ( `  const [rush, close, side] = ['rush', 'close', 'side'].map((name) => reel.row.indexOf(name));` )
      ( `  const moments = Array.from({ length: Math.ceil((till - from) * 4) + 1 }, (_, i) => {` )
      ( `    const t = from + i / 4;` )
      ( `    const row = reel.rows[Math.min(Math.round(t * reel.ticks), reel.rows.length - 1)];` )
      ( `    const loud = row[close] ** 1.3 * (0.1 + 1.25 * row[rush] ** 1.4) * Math.min(1, t / 15);` )
      ( `    return { at: i / 4, loud, side: row[side] };` )
      ( `  });` )
      ( `  for (const [frequency, q, loudness, beat, colour] of WINGS) {` )
      ( `    const where = pan(0, groups[0]);` )
      ( `    const level = gain(0, where);` )
      ( `    const flutter = gain(0.75, level);` )
      ( `    where.connect(groups[1]);` )
      ( `    line(` )
      ( `      where.pan,` )
      ( `      moments.map(({ at, side: value }) => [at, value]),` )
      ( `    );` )
      ( `    line(` )
      ( `      level.gain,` )
      ( `      moments.map(({ at, loud }) => [at, loudness * loud]),` )
      ( `    );` )
      ( `    loop(sound.noise, filter('bandpass', frequency, q, flutter), colour, from);` )
      ( `    // uneven beating: two slow waves that drift against each other. They go on where the last section ended` )
      ( `    for (const [k, force] of [` )
      ( `      [1, 0.16],` )
      ( `      [0.618, 0.13],` )
      ( `    ]) {` )
      ( `      const phase = 2 * Math.PI * ((beat * k * from) % 1);` )
      ( `      const start = [` )
      ( `        [0, Math.sin(phase)],` )
      ( `        [0, Math.cos(phase)],` )
      ( `      ].map((list) => new Float32Array(list));` )
      ( `      const voice = tone(beat * k, gain(force, flutter.gain));` )
      ( `      voice.setPeriodicWave(context.createPeriodicWave(...start, { disableNormalization: true }));` )
      ( `      voice.start();` )
      ( `    }` )
      ( `  }` )
      ( `}` )
      ( `` )
      ( `// Every section is computed together with the one before, so its echo is already in the room.` )
      ( `async function makeSection(number) {` )
      ( `  const start = number * reel.section;` )
      ( `  const from = Math.max(0, start - reel.section);` )
      ( `  const till = Math.min(reel.length, start + reel.section + SEAM);` )
      ( `  const last = till === reel.length;` )
      ( `  const tools = toolsFor(offline(2, till - from));` )
      ( `  const { context, gain, play, glue } = tools;` )
      ( `  const end = glue();` )
      ( `  play(sound.music, end, 0, from);` )
      ( `  wings(tools, [end, echo(tools, sound.room, gain(0.35 * ECHO.level, end))], from, till);` )
      ( `  const whole = await context.startRendering();` )
      ( `  const section = newBuffer(till - start);` )
      ( `  const skip = (start - from) * RATE;` )
      ( `  const seam = SEAM * RATE;` )
      ( `  for (const k of [0, 1]) {` )
      ( `    const data = section.getChannelData(k);` )
      ( `    data.set(whole.getChannelData(k).subarray(skip, skip + data.length));` )
      ( `    for (let i = 0; i < data.length; i++) {` )
      ( `      const left = data.length - i;` )
      ( `      const fadeIn = number ? i / seam : 1;` )
      ( `      const fadeOut = left / (last ? 2.2 * RATE : seam);` )
      ( `      data[i] *= sound.level * Math.min(1, fadeIn, fadeOut);` )
      ( `    }` )
      ( `  }` )
      ( `  sound.sections[number] = section;` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD loading.
    result = VALUE #(
      ( `const RESERVE = 1.4; // ABAP may get slower while the film is running` )
      ( `const EDGE = 0.15; // the curves need two rows more than the moment itself` )
      ( `const wanted = new URLSearchParams(location.search).get('t'); // "?t=42" shows one moment of the film` )
      ( `const still = wanted === null ? null : Math.max(0, Number(wanted) || 0);` )
      ( `const loading = { next: 0, state: '', ready: 0, seconds: [], failed: false, stage: null, music: null };` )
      ( `` )
      ( `const drawnTill = () => (loading.next < reel.sections ? loading.next * reel.section - EDGE : reel.length);` )
      ( `const readyTill = () =>` )
      ( `  loading.ready < reel.sections ? loading.ready * reel.section - EDGE : reel.length;` )
      ( `` )
      ( `// Nobody shall wait in the middle of the film: every section has to be there before it is needed.` )
      ( `function safeFrom(t) {` )
      ( `  if (loading.ready === reel.sections) return true;` )
      ( `  if (loading.failed || !loading.ready) return false;` )
      ( `  const pace = Math.max(...loading.seconds.slice(-3)) * RESERVE;` )
      ( `  for (let number = loading.ready; number < reel.sections; number++) {` )
      ( `    const left = number * reel.section - EDGE - t;` )
      ( `    if (left < (number - loading.ready + 1) * pace) return false;` )
      ( `  }` )
      ( `  return true;` )
      ( `}` )
      ( `` )
      ( `async function loadSection(number) {` )
      ( `  const begin = performance.now();` )
      ( `  const { content, state } = await askSection(number, loading.state);` )
      ( `  for (const list of ['rows', 'bodies', 'names']) reel[list].push(...content[list]);` )
      ( `  loading.seconds.push((performance.now() - begin) / 1000);` )
      ( `  loading.state = state;` )
      ( `  loading.next = number + 1;` )
      ( `}` )
      ( `` )
      ( `async function load() {` )
      ( `  loading.failed = false;` )
      ( `  try {` )
      ( `    while (loading.next < reel.sections && (still === null || still >= drawnTill())) {` )
      ( `      const number = loading.next;` )
      ( `      await loadSection(number);` )
      ( `      await loading.stage;` )
      ( `      onPicture();` )
      ( `      // the sound of this section is made while ABAP computes the next one` )
      ( `      loading.music = loading.music` )
      ( `        .then(() => still === null && makeSection(number))` )
      ( `        .catch((error) => console.error(error))` )
      ( `        .then(() => {` )
      ( `          loading.ready = number + 1;` )
      ( `          onReady();` )
      ( `        });` )
      ( `    }` )
      ( `  } catch (error) {` )
      ( `    console.error(error);` )
      ( `    loading.failed = true;` )
      ( `    onReady();` )
      ( `  }` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD screen.
    result = VALUE #(
      ( `const startButton = document.getElementById('start');` )
      ( `const hint = document.getElementById('hint');` )
      ( `const note = document.getElementById('note');` )
      ( `let detail = 1; // slow machines get fewer pixels` )
      ( `let shown = null; // the moment we see` )
      ( `` )
      ( `function say(message, more) {` )
      ( `  hint.textContent = message;` )
      ( `  if (more) hint.appendChild(document.createElement('small')).textContent = more;` )
      ( `}` )
      ( `` )
      ( `function show(t) {` )
      ( `  shown = t;` )
      ( `  draw(t);` )
      ( `}` )
      ( `` )
      ( `// fills the window, never more than Full HD inside` )
      ( `function fit() {` )
      ( `  const width = Math.min(innerWidth, innerHeight * ASPECT);` )
      ( `  canvas.style.width = width + 'px';` )
      ( `  canvas.style.height = width / ASPECT + 'px';` )
      ( `  resize(clamp(width * Math.min(devicePixelRatio || 1, 2) * detail, 640, 1920));` )
      ( `}` )
      ( `` )
      ( `function weaker() {` )
      ( `  detail *= 0.88;` )
      ( `  portion = Math.max(0.3, portion * 0.8);` )
      ( `  fit();` )
      ( `}` )
      ( `` )
      ( `// The flight through the swarm is the heaviest moment. It is not here yet when we have to know how strong` )
      ( `// this machine is, so we put the camera into the swarm of the first section.` )
      ( `function tune() {` )
      ( `  const pixel = new Uint8Array(4);` )
      ( `  const enter = (row) => ({ ...row, eye: row.heart, near: 1, focus: 14 });` )
      ( `  const cost = () => {` )
      ( `    const begin = performance.now();` )
      ( `    draw(COVERS.at(-1), enter);` )
      ( `    gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, pixel);` )
      ( `    return performance.now() - begin;` )
      ( `  };` )
      ( `  for (let i = 0; i < 6; i++) {` )
      ( `    cost();` )
      ( `    if (Math.min(cost(), cost(), cost()) < 15 || detail < 0.5 || portion < 0.35) return;` )
      ( `    weaker();` )
      ( `  }` )
      ( `}` )
      ( `` )
      ( `// The first picture is the moment when the light reaches the swarm. As soon as ABAP has come that far,` )
      ( `// it gives way to the swarm above the water.` )
      ( `const COVERS = [48.6, 7.8];` )
      ( `` )
      ( `function showCover() {` )
      ( `  const best = COVERS.find((t) => t < drawnTill());` )
      ( `  if (!best || best === shown || film.started) return;` )
      ( `  if (shown === null) {` )
      ( `    fit();` )
      ( `    tune();` )
      ( `  } else {` )
      ( `    dissolve();` )
      ( `  }` )
      ( `  show(best);` )
      ( `  canvas.className = 'on';` )
      ( `}` )
      ( `` )
      ( `// keeps the old picture on top of the new one and lets it fade` )
      ( `function dissolve() {` )
      ( `  const old = document.createElement('canvas');` )
      ( `  old.width = canvas.width;` )
      ( `  old.height = canvas.height;` )
      ( `  old.style.cssText = canvas.style.cssText;` )
      ( `  old.className = 'old';` )
      ( `  draw(shown); // a picture can only be copied right after it was drawn` )
      ( `  old.getContext('2d').drawImage(canvas, 0, 0);` )
      ( `  old.addEventListener('animationend', () => old.remove());` )
      ( `  canvas.after(old);` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD player.
    result = VALUE #(
      ( `// "running" is what the viewer wants, "playing" what really happens` )
      ( `const film = {` )
      ( `  started: false,` )
      ( `  running: false,` )
      ( `  playing: false,` )
      ( `  waiting: false,` )
      ( `  at: 0,` )
      ( `  since: 0,` )
      ( `  last: 0,` )
      ( `  frames: [],` )
      ( `};` )
      ( `let audio = null;` )
      ( `let voice = null;` )
      ( `` )
      ( `const delay = () => audio.outputLatency || audio.baseLatency || 0;` )
      ( `const passed = () => (film.playing ? (performance.now() - film.since) / 1000 : 0);` )
      ( `const now = () => clamp(film.at + passed(), 0, reel.length);` )
      ( `` )
      ( `function hush() {` )
      ( `  if (!voice) return;` )
      ( `  const { level, sources } = voice;` )
      ( `  voice = null;` )
      ( `  level.gain.setTargetAtTime(0, audio.currentTime, 0.012);` )
      ( `  for (const source of sources) source.stop(audio.currentTime + 0.08);` )
      ( `}` )
      ( `` )
      ( `// sound from the current moment on` )
      ( `function sing() {` )
      ( `  if (film.at >= reel.length - 0.05) return;` )
      ( `  const level = audio.createGain();` )
      ( `  level.connect(audio.destination);` )
      ( `  level.gain.setValueAtTime(0, audio.currentTime);` )
      ( `  level.gain.linearRampToValueAtTime(1, audio.currentTime + 0.02);` )
      ( `  const next = Math.floor(film.at / reel.section);` )
      ( `  voice = { level, begin: audio.currentTime + 0.03, from: film.at, next, sources: [] };` )
      ( `  film.since = performance.now() + 30 + delay() * 1000;` )
      ( `  singOn();` )
      ( `}` )
      ( `` )
      ( `// hands the next sections to the sound card, as many as there are` )
      ( `function singOn() {` )
      ( `  while (voice && sound.sections[voice.next]) {` )
      ( `    const source = audio.createBufferSource();` )
      ( `    const ahead = voice.next * reel.section - voice.from;` )
      ( `    source.buffer = sound.sections[voice.next++];` )
      ( `    source.connect(voice.level);` )
      ( `    source.start(voice.begin + Math.max(0, ahead), Math.max(0, -ahead));` )
      ( `    voice.sources.push(source);` )
      ( `  }` )
      ( `}` )
      ( `` )
      ( `function stop() {` )
      ( `  film.at = now();` )
      ( `  film.playing = false;` )
      ( `  film.waiting = false;` )
      ( `  document.body.className = '';` )
      ( `  hush();` )
      ( `}` )
      ( `` )
      ( `function play() {` )
      ( `  Object.assign(film, { playing: true, since: performance.now(), last: 0, frames: [] });` )
      ( `  document.body.className = 'playing';` )
      ( `  audio.resume();` )
      ( `  sing();` )
      ( `  requestAnimationFrame(tick);` )
      ( `}` )
      ( `` )
      ( `// The film has caught up with ABAP, or somebody jumped ahead: the picture dims until it is safe to go on.` )
      ( `function wait() {` )
      ( `  film.waiting = true;` )
      ( `  document.body.className = 'waiting';` )
      ( `  note.textContent = loading.failed` )
      ( `    ? 'ABAP does not answer. Press space to ask again'` )
      ( `    : 'ABAP is still computing';` )
      ( `}` )
      ( `` )
      ( `function goOn() {` )
      ( `  stop();` )
      ( `  const here = film.at < readyTill() || loading.ready === reel.sections;` )
      ( `  if (!here || (film.running && !safeFrom(film.at))) wait();` )
      ( `  else if (film.running) play();` )
      ( `  else show(film.at);` )
      ( `}` )
      ( `` )
      ( `function finish() {` )
      ( `  stop();` )
      ( `  film.started = false;` )
      ( `  film.running = false;` )
      ( `  startButton.className = '';` )
      ( `  say('Play again');` )
      ( `}` )
      ( `` )
      ( `function tick(stamp) {` )
      ( `  if (!film.playing) return;` )
      ( `  // the sound card keeps the time, the picture follows without a jerk` )
      ( `  if (voice) {` )
      ( `    const heard = voice.from + audio.currentTime - voice.begin - delay();` )
      ( `    const off = heard - now();` )
      ( `    if (heard > voice.from) film.since -= Math.abs(off) > 0.12 ? off * 1000 : off * 20;` )
      ( `  }` )
      ( `  const t = now();` )
      ( `  if (t >= readyTill() && loading.ready < reel.sections) return goOn();` )
      ( `  show(t);` )
      ( `  if (t >= reel.length) return finish();` )
      ( `  // still too slow while running: fewer pixels` )
      ( `  if (film.last) film.frames.push(stamp - film.last);` )
      ( `  film.last = stamp;` )
      ( `  if (film.frames.length > 90) {` )
      ( `    const usual = film.frames.sort((a, b) => a - b)[45];` )
      ( `    if (usual > 24 && detail > 0.5) weaker();` )
      ( `    film.frames = [];` )
      ( `  }` )
      ( `  requestAnimationFrame(tick);` )
      ( `}` )
      ( `` )
      ( `function begin() {` )
      ( `  if (film.started || startButton.disabled) return;` )
      ( `  if (loading.failed && !reel.sections) return location.reload();` )
      ( `  film.running = true;` )
      ( `  audio ??= new AudioContext({ latencyHint: 'playback' });` )
      ( `  if (loading.failed) load();` )
      ( `  if (!safeFrom(0)) {` )
      ( `    say('One moment', 'it starts by itself');` )
      ( `    return;` )
      ( `  }` )
      ( `  film.started = true;` )
      ( `  film.at = 0;` )
      ( `  startButton.className = 'off';` )
      ( `  startButton.blur();` )
      ( `  goOn();` )
      ( `}` )
      ( `` )
      ( `function toggle() {` )
      ( `  if (!film.started) return begin();` )
      ( `  if (loading.failed) load();` )
      ( `  film.running = film.waiting || !film.running;` )
      ( `  goOn();` )
      ( `}` )
      ( `` )
      ( `function jump(seconds) {` )
      ( `  if (!film.started) return;` )
      ( `  film.at = clamp(now() + seconds, 0, reel.length - 0.02);` )
      ( `  film.since = performance.now();` )
      ( `  goOn();` )
      ( `}` )
      ( `` )
      ( `function fullscreen() {` )
      ( `  if (document.fullscreenElement) document.exitFullscreen();` )
      ( `  else document.documentElement.requestFullscreen();` )
      ( `}` ) ).
  ENDMETHOD.

  METHOD start.
    result = VALUE #(
      ( `function onPicture() {` )
      ( `  if (still === null) return showCover();` )
      ( `  if (still >= drawnTill() && loading.next < reel.sections) return;` )
      ( `  startButton.className = 'off';` )
      ( `  fit();` )
      ( `  show(Math.min(still, reel.length));` )
      ( `  canvas.className = 'on';` )
      ( `}` )
      ( `` )
      ( `function onReady() {` )
      ( `  if (still !== null) return;` )
      ( `  singOn();` )
      ( `  if (film.waiting) goOn();` )
      ( `  if (film.started) return;` )
      ( `  if (loading.failed) say('ABAP does not answer', 'click to ask again');` )
      ( `  else if (film.running) begin();` )
      ( `  else if (safeFrom(0)) say('Click to play', ``with sound \u00b7 ${Math.round(reel.length)} seconds``);` )
      ( `}` )
      ( `` )
      ( `function listen() {` )
      ( `  const keys = { Space: toggle, KeyF: fullscreen, ArrowLeft: () => jump(-5), ArrowRight: () => jump(5) };` )
      ( `  startButton.addEventListener('click', begin);` )
      ( `  addEventListener('keydown', (event) => {` )
      ( `    const { code, metaKey, ctrlKey, altKey } = event;` )
      ( `    if (metaKey || ctrlKey || altKey || !keys[code]) return;` )
      ( `    event.preventDefault();` )
      ( `    keys[code]();` )
      ( `  });` )
      ( `  addEventListener('resize', () => {` )
      ( `    if (shown === null) return;` )
      ( `    fit();` )
      ( `    if (!film.playing) show(shown);` )
      ( `  });` )
      ( `}` )
      ( `` )
      ( `// 420,000 lights take a moment. The page shall not freeze meanwhile.` )
      ( `async function prepareStage() {` )
      ( `  let last = performance.now();` )
      ( `  for (const _ of gather()) {` )
      ( `    if (performance.now() - last < 30) continue;` )
      ( `    await sleep(0);` )
      ( `    last = performance.now();` )
      ( `  }` )
      ( `  makeSigns();` )
      ( `  setUp();` )
      ( `}` )
      ( `` )
      ( `function giveUp() {` )
      ( `  startButton.disabled = true;` )
      ( `  say('This film needs a browser with WebGL 2');` )
      ( `}` )
      ( `` )
      ( `async function main() {` )
      ( `  if (!gl) return giveUp();` )
      ( `  listen(); // whoever clicks before ABAP has said a word is not forgotten` )
      ( `  try {` )
      ( `    const [header, source] = await Promise.all([askHeader(), askSource()]);` )
      ( `    Object.assign(reel, header);` )
      ( `    readText(source);` )
      ( `  } catch (error) {` )
      ( `    console.error(error);` )
      ( `    loading.failed = true;` )
      ( `    return say('ABAP does not answer', 'click to ask again');` )
      ( `  }` )
      ( `  load();` )
      ( `  loading.stage = prepareStage().catch((error) => {` )
      ( `    console.error(error);` )
      ( `    giveUp();` )
      ( `    return new Promise(() => {}); // there is nothing to show, so nothing goes on` )
      ( `  });` )
      ( `  loading.music = still === null ? makeMusic() : Promise.resolve();` )
      ( `}` )
      ( `` )
      ( `main();` ) ).
  ENDMETHOD.

ENDCLASS.
