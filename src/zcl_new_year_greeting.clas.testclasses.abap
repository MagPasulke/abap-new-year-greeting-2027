*"* use this source file for your ABAP unit test classes

"! The expected numbers come from the first version of the film, which was
"! calculated in the browser.
CLASS ltc_tools DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    CONSTANTS hair TYPE f VALUE '0.0000000001'.

    METHODS dice_are_the_same_everywhere FOR TESTING RAISING cx_static_check.
    METHODS noise_is_the_same_everywhere FOR TESTING RAISING cx_static_check.
    METHODS curve_meets_its_keys FOR TESTING RAISING cx_static_check.
    METHODS curve_stays_between_its_keys FOR TESTING RAISING cx_static_check.
    METHODS json_rounds_like_a_browser FOR TESTING RAISING cx_static_check.
    METHODS json_escapes_text FOR TESTING RAISING cx_static_check.
ENDCLASS.


CLASS ltc_tools IMPLEMENTATION.

  METHOD dice_are_the_same_everywhere.
    DATA(dice) = NEW lcl_dice( 31 ).
    cl_abap_unit_assert=>assert_equals( act = dice->roll( )
                                        exp = CONV f( '0.7839100104756653' )
                                        tol = hair ).
    cl_abap_unit_assert=>assert_equals( act = dice->roll( )
                                        exp = CONV f( '0.24203091743402183' )
                                        tol = hair ).
  ENDMETHOD.


  METHOD noise_is_the_same_everywhere.
    DATA(noise) = NEW lcl_noise( ).
    cl_abap_unit_assert=>assert_equals( act = noise->at( x = '1.3'
                                                         y = '-2.7'
                                                         z = '0.4' )
                                        exp = CONV f( '0.2871558732323898' )
                                        tol = hair ).
    cl_abap_unit_assert=>assert_equals( act = noise->at( x = '300.2'
                                                         y = '5.5'
                                                         z = '-1000.1' )
                                        exp = CONV f( '0.34118471419383534' )
                                        tol = hair ).
  ENDMETHOD.


  METHOD curve_meets_its_keys.
    DATA(curve) = NEW lcl_curve( VALUE #( ( at = 1 x = 5 y = -1 )
                                          ( at = 2 x = 7 y = 3 )
                                          ( at = 4 x = 6 y = 4 ) ) ).
    cl_abap_unit_assert=>assert_equals( act = curve->value( 0 )
                                        exp = CONV f( 5 ) ).
    cl_abap_unit_assert=>assert_equals( act = curve->place( 2 )-y
                                        exp = CONV f( 3 )
                                        tol = hair ).
    cl_abap_unit_assert=>assert_equals( act = curve->value( 9 )
                                        exp = CONV f( 6 ) ).
  ENDMETHOD.


  METHOD curve_stays_between_its_keys.
    DATA(curve) = NEW lcl_curve( VALUE #( ( at = 0 x = 0 )
                                          ( at = 1 x = 1 )
                                          ( at = 2 x = 1 )
                                          ( at = 9 x = 0 ) ) ).
    DO 90 TIMES.
      cl_abap_unit_assert=>assert_number_between( lower  = 0
                                                  upper  = 1
                                                  number = curve->value( CONV f( sy-index ) / 10 ) ).
    ENDDO.
  ENDMETHOD.


  METHOD json_rounds_like_a_browser.
    DATA(values) = VALUE lcl_space=>ty_numbers( ( CONV f( '0.5' ) )
                                                ( CONV f( '-2.5' ) )
                                                ( CONV f( '-1060.668814' ) )
                                                ( CONV f( '0.000006' ) )
                                                ( CONV f( '-0.000001' ) )
                                                ( CONV f( 120 ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lcl_json=>numbers( values )
                                        exp = `[0.5,-2.5,-1060.66881,0.00001,0,120]` ).
    cl_abap_unit_assert=>assert_equals( act = lcl_json=>numbers( values   = values
                                                                 decimals = 0 )
                                        exp = `[1,-2,-1061,0,0,120]` ).
  ENDMETHOD.


  METHOD json_escapes_text.
    cl_abap_unit_assert=>assert_equals( act = lcl_json=>text( `"2027" \ ABAP` )
                                        exp = `"\"2027\" \\ ABAP"` ).
  ENDMETHOD.

ENDCLASS.


CLASS ltc_memory DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS recalls_what_it_kept FOR TESTING RAISING cx_static_check.
    METHODS refuses_wrong_length FOR TESTING RAISING cx_static_check.
    METHODS refuses_wrong_characters FOR TESTING RAISING cx_static_check.
    METHODS refuses_wild_numbers FOR TESTING RAISING cx_static_check.
    METHODS refuses_to_invent FOR TESTING RAISING cx_static_check.
ENDCLASS.


CLASS ltc_memory IMPLEMENTATION.

  METHOD recalls_what_it_kept.
    DATA(memory) = NEW lcl_memory( ).
    memory->keep( '-109.123456789012' ).
    memory->keep_vector( VALUE #( x = 1 y = '-0.000000123' ) ).

    DATA(later) = NEW lcl_memory( ).
    later->learn( text = memory->as_text( )
                  size = 4 ).
    cl_abap_unit_assert=>assert_equals( act = later->recall( low  = -200
                                                             high = 200 )
                                        exp = CONV f( '-109.123456789012' ) ).
    DATA(vector) = later->recall_vector( 2 ).
    cl_abap_unit_assert=>assert_equals( act = vector-x
                                        exp = CONV f( 1 ) ).
    cl_abap_unit_assert=>assert_equals( act = vector-y
                                        exp = CONV f( '-0.000000123' )
                                        tol = '0.00000000000001' ).
  ENDMETHOD.


  METHOD refuses_wrong_length.
    TRY.
        NEW lcl_memory( )->learn( text = `0123456789ABCDE`
                                  size = 1 ).
        cl_abap_unit_assert=>fail( ).
      CATCH lcx_film.
        RETURN.
    ENDTRY.
  ENDMETHOD.


  METHOD refuses_wrong_characters.
    TRY.
        NEW lcl_memory( )->learn( text = `0123456789abcdef`
                                  size = 1 ).
        cl_abap_unit_assert=>fail( ).
      CATCH lcx_film.
        RETURN.
    ENDTRY.
  ENDMETHOD.


  METHOD refuses_wild_numbers.
    DATA(memory) = NEW lcl_memory( ).
    TRY.
        memory->learn( text = `7FFFFFFFFFFFFFFF`
                       size = 1 ).
        memory->recall( low  = 0
                        high = 109 ).
        cl_abap_unit_assert=>fail( ).
      CATCH lcx_film.
        RETURN.
    ENDTRY.
  ENDMETHOD.


  METHOD refuses_to_invent.
    TRY.
        NEW lcl_memory( )->recall( low  = 0
                                   high = 1 ).
        cl_abap_unit_assert=>fail( ).
      CATCH lcx_film.
        RETURN.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.


CLASS ltc_screenplay DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS only_waves_come_twice FOR TESTING RAISING cx_static_check.
    METHODS topics_come_one_by_one FOR TESTING RAISING cx_static_check.
    METHODS number_ends_at_the_horizon FOR TESTING RAISING cx_static_check.
    METHODS shown_lines_are_in_the_code FOR TESTING RAISING cx_static_check.
ENDCLASS.


CLASS ltc_screenplay IMPLEMENTATION.

  METHOD only_waves_come_twice.
    DATA effects TYPE SORTED TABLE OF string WITH UNIQUE KEY table_line.

    LOOP AT lcl_screenplay=>topics INTO DATA(topic) WHERE effect <> lcl_screenplay=>effect-wave.
      INSERT topic-effect INTO TABLE effects.
      cl_abap_unit_assert=>assert_subrc( msg = |Somebody else already has { topic-effect }| ).
    ENDLOOP.
  ENDMETHOD.


  METHOD topics_come_one_by_one.
    DATA(before) = CONV f( 0 ).
    LOOP AT lcl_screenplay=>topics INTO DATA(topic).
      cl_abap_unit_assert=>assert_true( act = xsdbool( topic-at > before AND topic-at < lcl_screenplay=>greeting-at )
                                        msg = |{ topic-effect } comes at a wrong time| ).
      cl_abap_unit_assert=>assert_equals( act = lines( topic-notes )
                                          exp = 3
                                          msg = |{ topic-effect } needs three notes| ).
      cl_abap_unit_assert=>assert_equals( act = xsdbool( topic-name IS INITIAL )
                                          exp = xsdbool( topic-ahead = 0 )
                                          msg = |{ topic-effect } needs both, a name and a sign, or none| ).
      before = topic-at.
    ENDLOOP.
  ENDMETHOD.


  METHOD number_ends_at_the_horizon.
    DATA(number) = NEW lcl_number( ).
    DATA(last) = number->points[ lines( number->points ) ]-place.
    cl_abap_unit_assert=>assert_equals( act = lcl_json=>vector( last )
                                        exp = `[16,6.5,-1500]` ).
    cl_abap_unit_assert=>assert_equals( act = number->seconds
                                        exp = CONV f( '22.372' )
                                        tol = '0.0001' ).
  ENDMETHOD.


  METHOD shown_lines_are_in_the_code.
    DATA(text) = substring_after( val = lcl_code=>text( )
                                  sub = |\nCLASS zcl_swarm IMPLEMENTATION.| ).
    LOOP AT lcl_code=>rows( ) INTO DATA(row).
      text = substring_after( val = text
                              sub = row-text ).
      cl_abap_unit_assert=>assert_not_initial( act = text
                                               msg = |{ row-text } is not in the code| ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_char_cp( act = text
                                         exp = |*{ lcl_code=>run-from }*{ lcl_code=>run-till }*| ).
  ENDMETHOD.

ENDCLASS.


CLASS ltc_film DEFINITION FINAL FOR TESTING
  DURATION MEDIUM
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    CLASS-DATA first TYPE lcl_film=>ty_section.
    CLASS-DATA second TYPE lcl_film=>ty_section.

    CLASS-METHODS class_setup RAISING cx_static_check.

    METHODS swarm_starts_at_home FOR TESTING RAISING cx_static_check.
    METHODS camera_starts_on_the_flat FOR TESTING RAISING cx_static_check.
    METHODS swarm_flies_on FOR TESTING RAISING cx_static_check.
    METHODS camera_flies_on FOR TESTING RAISING cx_static_check.
    METHODS nothing_follows_the_end FOR TESTING RAISING cx_static_check.
    METHODS refuses_unknown_sections FOR TESTING RAISING cx_static_check.
    METHODS refuses_a_missing_state FOR TESTING RAISING cx_static_check.
    METHODS refuses_a_needless_state FOR TESTING RAISING cx_static_check.
    METHODS refuses_a_foreign_state FOR TESTING RAISING cx_static_check.
    METHODS refuses_a_cut_state FOR TESTING RAISING cx_static_check.
    METHODS refuses_a_wild_state FOR TESTING RAISING cx_static_check.
    METHODS survives_a_lost_bird FOR TESTING RAISING cx_static_check.

    "! @parameter part | Name of the list in the content
    "! @parameter row  | Counted from 1
    METHODS numbers_of
      IMPORTING
        content       TYPE string
        part          TYPE string
        row           TYPE i
      RETURNING
        VALUE(result) TYPE lcl_space=>ty_numbers.

    "! @parameter exp | The first numbers, separated by commas
    METHODS assert_starts_with
      IMPORTING
        act TYPE lcl_space=>ty_numbers
        exp TYPE string
        tol TYPE f.

    METHODS assert_refused
      IMPORTING
        number TYPE i
        state  TYPE string.
ENDCLASS.


CLASS ltc_film IMPLEMENTATION.

  METHOD class_setup.
    first = lcl_film=>section( 0 ).
    second = lcl_film=>section( number = 1
                                state  = first-state ).
  ENDMETHOD.


  METHOD swarm_starts_at_home.
    assert_starts_with( act = numbers_of( content = first-content
                                          part    = `bodies`
                                          row     = 1 )
                        exp = `-3400,2200,-11200,1575,1450,750,1225,1450,750`
                        tol = '1.1' ).
  ENDMETHOD.


  METHOD camera_starts_on_the_flat.
    assert_starts_with( act = numbers_of( content = first-content
                                          part    = `rows`
                                          row     = 1 )
                        exp = `0,-29.68,22,-110.6,-14,3,62,-0.11367,-0.02107,-0.9933,0.00926,37,175.18796,0,0.86217,`
                           && `1,1.05,0.8,0,0,0,0,0,-2.6,0.03682,0.08628,-0.01998,0,0`
                        tol = '0.001' ).
  ENDMETHOD.


  METHOD swarm_flies_on.
    assert_starts_with( act = numbers_of( content = second-content
                                          part    = `bodies`
                                          row     = 40 )
                        exp = `2739,3426,-9581,-484,1359,-326,-405,1210,-270`
                        tol = '1.1' ).
  ENDMETHOD.


  METHOD camera_flies_on.
    assert_starts_with( act = numbers_of( content = second-content
                                          part    = `rows`
                                          row     = 160 )
                        exp = `15.95,32.90096,34.13733,-95.40268,-3.42204,3.17269,58.42377,0.167,0.08768,-0.98205,`
                           && `-0.01028,36.41373,155.97292,0,1.09551,1,1.02083,0.81337,1,0,15.95,0,0,-2.6,0.1765,`
                           && `0.59295,0.21271,8.16328,-223.25`
                        tol = '0.001' ).
  ENDMETHOD.


  METHOD nothing_follows_the_end.
    " Section 13 cannot know that this swarm is much too young. The number is the
    " first one in the state, 13 times two to the power of fifty.
    DATA(last) = lcl_film=>section( number = 13
                                    state  = replace( val  = first-state
                                                      off  = 0
                                                      len  = 16
                                                      with = `0034000000000000` ) ).
    cl_abap_unit_assert=>assert_initial( last-state ).
    cl_abap_unit_assert=>assert_equals( act = lines( numbers_of( content = last-content
                                                                 part    = `rows`
                                                                 row     = 104 ) )
                                        exp = lines( lcl_camera=>names( ) ) ).
  ENDMETHOD.


  METHOD refuses_unknown_sections.
    assert_refused( number = -1
                    state  = `` ).
    " Even if the state says that number 14 comes next
    assert_refused( number = 14
                    state  = replace( val  = first-state
                                      off  = 0
                                      len  = 16
                                      with = `0038000000000000` ) ).
  ENDMETHOD.


  METHOD refuses_a_missing_state.
    assert_refused( number = 1
                    state  = `` ).
  ENDMETHOD.


  METHOD refuses_a_needless_state.
    assert_refused( number = 0
                    state  = first-state ).
  ENDMETHOD.


  METHOD refuses_a_foreign_state.
    assert_refused( number = 2
                    state  = first-state ).
  ENDMETHOD.


  METHOD refuses_a_cut_state.
    assert_refused( number = 1
                    state  = substring( val = first-state
                                        len = strlen( first-state ) - 1 ) ).
  ENDMETHOD.


  METHOD refuses_a_wild_state.
    assert_refused( number = 1
                    state  = replace( val  = first-state
                                      off  = strlen( first-state ) - 16
                                      len  = 16
                                      with = `7FFFFFFFFFFFFFFF` ) ).
  ENDMETHOD.


  METHOD survives_a_lost_bird.
    " Allowed, but a kilometre away from everybody else in every direction.
    " The first position follows the number of the section and the time.
    DATA(lost) = lcl_film=>section( number = 1
                                    state  = replace( val  = first-state
                                                      off  = 32
                                                      len  = 48
                                                      with = repeat( val = `0FA0000000000000`
                                                                     occ = 3 ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( numbers_of( content = lost-content
                                                                 part    = `rows`
                                                                 row     = 160 ) )
                                        exp = lines( lcl_camera=>names( ) ) ).
  ENDMETHOD.


  METHOD numbers_of.
    DATA(rows) = substring_after( val = content
                                  sub = |"{ part }":[| ).
    DATA(text) = substring_after( val = segment( val   = rows
                                                 index = row
                                                 sep   = `]` )
                                  sub = `[` ).
    SPLIT text AT `,` INTO TABLE DATA(numbers).
    result = VALUE #( FOR number IN numbers
                      ( CONV f( number ) ) ).
  ENDMETHOD.


  METHOD assert_starts_with.
    SPLIT exp AT `,` INTO TABLE DATA(numbers).
    LOOP AT numbers INTO DATA(number).
      DATA(index) = sy-tabix.
      cl_abap_unit_assert=>assert_equals( act = act[ index ]
                                          exp = CONV f( number )
                                          tol = tol
                                          msg = |Number { index }| ).
    ENDLOOP.
  ENDMETHOD.


  METHOD assert_refused.
    TRY.
        lcl_film=>section( number = number
                           state  = state ).
        cl_abap_unit_assert=>fail( |Section { number } should have been refused| ).
      CATCH lcx_film.
        RETURN.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.


CLASS ltc_page DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS only_own_parts_are_allowed FOR TESTING RAISING cx_static_check.
    METHODS has_what_the_script_needs FOR TESTING RAISING cx_static_check.
ENDCLASS.


CLASS ltc_page IMPLEMENTATION.

  METHOD only_own_parts_are_allowed.
    DATA(headers) = lcl_page=>headers( ).
    DATA(policy) = headers[ name = `content-security-policy` ]-value.
    cl_abap_unit_assert=>assert_char_cp( act = policy
                                         exp = `default-src 'none'; script-src 'self'; style-src 'self';*` ).
    cl_abap_unit_assert=>assert_false( xsdbool( policy CS `unsafe` ) ).
    " So nothing may be written into the page itself or come from somewhere else
    DATA(document) = lcl_page=>document( ).
    LOOP AT VALUE string_table( ( `<style` )
                                ( `style="` )
                                ( `onclick` )
                                ( `http:` )
                                ( `https:` ) ) INTO DATA(forbidden).
      cl_abap_unit_assert=>assert_equals( act = count( val = document
                                                       sub = forbidden )
                                          exp = 0
                                          msg = forbidden ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( act = count( val = document
                                                     sub = `<script` )
                                        exp = count( val = document
                                                     sub = `<script src="?part=script" defer></script>` ) ).
  ENDMETHOD.

  METHOD has_what_the_script_needs.
    DATA(script) = lcl_browser=>script( ).
    DATA(document) = lcl_page=>document( ).
    LOOP AT VALUE string_table( ( `film` )
                                ( `start` )
                                ( `hint` )
                                ( `note` ) ) INTO DATA(id).
      cl_abap_unit_assert=>assert_char_cp( act = script
                                           exp = |*getElementById('{ id }')*| ).
      cl_abap_unit_assert=>assert_char_cp( act = document
                                           exp = |*id="{ id }"*| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


CLASS ltc_shaders DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS script_uses_every_shader FOR TESTING RAISING cx_static_check.
    METHODS fit_into_the_script FOR TESTING RAISING cx_static_check.
ENDCLASS.


CLASS ltc_shaders IMPLEMENTATION.

  METHOD script_uses_every_shader.
    " An unknown name would only be noticed in the browser
    DATA(script) = lcl_browser=>script( ).
    DATA(shaders) = lcl_shaders=>all( ).
    LOOP AT shaders INTO DATA(shader).
      cl_abap_unit_assert=>assert_char_cp( act = script
                                           exp = |*SHADERS.{ shader-name }*| ).
    ENDLOOP.
    SPLIT script AT `SHADERS.` INTO TABLE DATA(pieces).
    LOOP AT pieces INTO DATA(piece) FROM 2.
      DATA(name) = segment( val   = translate( val  = piece
                                               from = `),;`
                                               to   = `   ` )
                            index = 1
                            sep   = ` ` ).
      cl_abap_unit_assert=>assert_true( act = xsdbool( line_exists( shaders[ name = name ] ) )
                                        msg = name ).
    ENDLOOP.
  ENDMETHOD.

  METHOD fit_into_the_script.
    " They are sent as JavaScript texts, which end with a backtick
    LOOP AT lcl_shaders=>all( ) INTO DATA(shader).
      DATA(code) = concat_lines_of( table = shader-code
                                    sep   = |\n| ).
      cl_abap_unit_assert=>assert_equals( act = count( val = code
                                                       sub = '`' )
                                          exp = 0
                                          msg = shader-name ).
      cl_abap_unit_assert=>assert_equals( act = count( val = code
                                                       sub = `$` )
                                          exp = 0
                                          msg = shader-name ).
      cl_abap_unit_assert=>assert_equals( act = count( val = code
                                                       sub = `\` )
                                          exp = 0
                                          msg = shader-name ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


"! A request with the values of the test
CLASS ltd_request DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PUBLIC SECTION.
    INTERFACES if_web_http_request PARTIALLY IMPLEMENTED.

    METHODS constructor
      IMPORTING
        method TYPE string DEFAULT `GET`
        part   TYPE string OPTIONAL
        number TYPE string OPTIONAL
        state  TYPE string OPTIONAL
        site   TYPE string DEFAULT `same-origin`
        client TYPE string OPTIONAL.

  PRIVATE SECTION.
    DATA method TYPE string.
    DATA state TYPE string.
    DATA site TYPE string.
    DATA fields TYPE if_web_http_request=>name_value_pairs.
ENDCLASS.


CLASS ltd_request IMPLEMENTATION.

  METHOD constructor.
    me->method = method.
    me->state  = state.
    me->site   = site.
    fields = VALUE #( ( name  = `part`
                        value = part )
                      ( name  = `number`
                        value = number )
                      ( name  = `sap-client`
                        value = client ) ).
  ENDMETHOD.

  METHOD if_web_http_request~get_method.
    r_value = method.
  ENDMETHOD.

  METHOD if_web_http_request~get_form_field.
    r_value = VALUE #( fields[ name = i_name ]-value OPTIONAL ).
  ENDMETHOD.

  METHOD if_web_http_request~get_header_field.
    r_value = COND #( WHEN i_name = `sec-fetch-site` THEN site ).
  ENDMETHOD.

  METHOD if_web_http_request~get_text.
    r_value = state.
  ENDMETHOD.

ENDCLASS.


"! Remembers what the browser would get
CLASS ltd_response DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PUBLIC SECTION.
    INTERFACES if_web_http_response PARTIALLY IMPLEMENTED.

    DATA status TYPE i READ-ONLY.
    DATA text TYPE string READ-ONLY.
    DATA compressed TYPE abap_bool READ-ONLY.

    "! @parameter breaks | No body can be written
    METHODS constructor
      IMPORTING
        breaks TYPE abap_bool DEFAULT abap_false.

    METHODS header
      IMPORTING
        name          TYPE string
      RETURNING
        VALUE(result) TYPE string.

  PRIVATE SECTION.
    DATA breaks TYPE abap_bool.
    DATA headers TYPE if_web_http_request=>name_value_pairs.
ENDCLASS.


CLASS ltd_response IMPLEMENTATION.

  METHOD constructor.
    me->breaks = breaks.
  ENDMETHOD.

  METHOD header.
    result = VALUE #( headers[ name = name ]-value OPTIONAL ).
  ENDMETHOD.

  METHOD if_web_http_response~set_status.
    status = i_code.
    r_value = me.
  ENDMETHOD.

  METHOD if_web_http_response~set_header_field.
    DELETE headers WHERE name = i_name.
    INSERT VALUE #( name  = i_name
                    value = i_value ) INTO TABLE headers.
    r_value = me.
  ENDMETHOD.

  METHOD if_web_http_response~set_header_fields.
    LOOP AT i_fields INTO DATA(field).
      if_web_http_response~set_header_field( i_name  = field-name
                                             i_value = field-value ).
    ENDLOOP.
    r_value = me.
  ENDMETHOD.

  METHOD if_web_http_response~set_text.
    IF breaks = abap_true.
      RAISE EXCEPTION NEW cx_web_message_error( ).
    ENDIF.
    text = i_text.
    r_value = me.
  ENDMETHOD.

  METHOD if_web_http_response~set_compression.
    compressed = abap_true.
  ENDMETHOD.

ENDCLASS.


CLASS ltc_service DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS every_part_has_its_type FOR TESTING RAISING cx_static_check.
    METHODS every_answer_is_protected FOR TESTING RAISING cx_static_check.
    METHODS section_leads_to_the_next_one FOR TESTING RAISING cx_static_check.
    METHODS wrong_method_is_not_allowed FOR TESTING RAISING cx_static_check.
    METHODS other_sites_may_not_compute FOR TESTING RAISING cx_static_check.
    METHODS nonsense_is_refused FOR TESTING RAISING cx_static_check.
    METHODS client_is_handed_on FOR TESTING RAISING cx_static_check.
    METHODS wrong_client_is_left_out FOR TESTING RAISING cx_static_check.
    METHODS long_state_is_refused FOR TESTING RAISING cx_static_check.
    METHODS failure_is_not_a_success FOR TESTING RAISING cx_static_check.

    METHODS answer_to
      IMPORTING
        request       TYPE REF TO ltd_request
        breaks        TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE REF TO ltd_response.

    METHODS assert_refused
      IMPORTING
        request TYPE REF TO ltd_request
        status  TYPE i
        msg     TYPE string OPTIONAL.
ENDCLASS.


CLASS ltc_service IMPLEMENTATION.

  METHOD answer_to.
    DATA(service) = NEW zcl_new_year_greeting( ).
    result = NEW #( breaks ).
    service->if_http_service_extension~handle_request( request  = request
                                                       response = result ).
  ENDMETHOD.

  METHOD assert_refused.
    DATA(response) = answer_to( request ).
    cl_abap_unit_assert=>assert_equals( act = response->status
                                        exp = status
                                        msg = msg ).
    cl_abap_unit_assert=>assert_initial( act = response->text
                                         msg = msg ).
    cl_abap_unit_assert=>assert_equals( act = response->header( `cache-control` )
                                        exp = `no-store`
                                        msg = msg ).
  ENDMETHOD.

  METHOD every_part_has_its_type.
    LOOP AT VALUE if_web_http_request=>name_value_pairs( ( name  = ``
                                                           value = `text/html` )
                                                         ( name  = `style`
                                                           value = `text/css` )
                                                         ( name  = `script`
                                                           value = `text/javascript` )
                                                         ( name  = `source`
                                                           value = `text/plain` )
                                                         ( name  = `header`
                                                           value = `application/json` ) ) INTO DATA(part).
      DATA(response) = answer_to( NEW #( part = part-name ) ).
      cl_abap_unit_assert=>assert_equals( act = response->status
                                          exp = 200
                                          msg = part-name ).
      cl_abap_unit_assert=>assert_equals( act = response->header( `content-type` )
                                          exp = |{ part-value }; charset=utf-8|
                                          msg = part-name ).
      cl_abap_unit_assert=>assert_not_initial( act = response->text
                                               msg = part-name ).
      cl_abap_unit_assert=>assert_true( act = response->compressed
                                        msg = part-name ).
    ENDLOOP.
  ENDMETHOD.

  METHOD every_answer_is_protected.
    LOOP AT VALUE string_table( ( `` )
                                ( `script` )
                                ( `nonsense` ) ) INTO DATA(part).
      DATA(response) = answer_to( NEW #( part = part ) ).
      LOOP AT lcl_page=>headers( ) INTO DATA(header).
        cl_abap_unit_assert=>assert_equals( act = response->header( header-name )
                                            exp = header-value
                                            msg = part ).
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD section_leads_to_the_next_one.
    DATA(response) = answer_to( NEW #( method = `POST`
                                       part   = `section`
                                       number = `0` ) ).
    DATA(section) = lcl_film=>section( 0 ).
    DATA(state) = escape( val    = section-state
                          format = cl_abap_format=>e_json_string ).
    cl_abap_unit_assert=>assert_equals( act = response->status
                                        exp = 200 ).
    cl_abap_unit_assert=>assert_equals( act = response->header( `content-type` )
                                        exp = `application/json; charset=utf-8` ).
    cl_abap_unit_assert=>assert_equals( act = response->text
                                        exp = |\{"content":{ section-content },"state":"{ state }"\}| ).
    " What the browser brings back is accepted
    response = answer_to( NEW #( method = `POST`
                                 part   = `section`
                                 number = `1`
                                 state  = section-state ) ).
    cl_abap_unit_assert=>assert_equals( act = response->status
                                        exp = 200 ).
  ENDMETHOD.

  METHOD wrong_method_is_not_allowed.
    assert_refused( request = NEW #( method = `POST` )
                    status  = 405 ).
    assert_refused( request = NEW #( part   = `section`
                                     number = `0` )
                    status  = 405 ).
    cl_abap_unit_assert=>assert_equals( act = answer_to( NEW #( part = `section` ) )->header( `allow` )
                                        exp = `POST` ).
  ENDMETHOD.

  METHOD other_sites_may_not_compute.
    assert_refused( request = NEW #( method = `POST`
                                     part   = `section`
                                     number = `0`
                                     site   = `cross-site` )
                    status  = 403 ).
    " A link from somewhere else to the film is fine
    cl_abap_unit_assert=>assert_equals( act = answer_to( NEW #( site = `cross-site` ) )->status
                                        exp = 200 ).
  ENDMETHOD.

  METHOD nonsense_is_refused.
    assert_refused( request = NEW #( part = `nonsense` )
                    status  = 404 ).
    LOOP AT VALUE string_table( ( `` )
                                ( `-1` )
                                ( `1.5` )
                                ( `99` )
                                ( `99999999999` )
                                ( `one` ) ) INTO DATA(number).
      assert_refused( request = NEW #( method = `POST`
                                       part   = `section`
                                       number = number )
                      status  = 400
                      msg     = number ).
    ENDLOOP.
    " Only the first section can do without a state
    assert_refused( request = NEW #( method = `POST`
                                     part   = `section`
                                     number = `1` )
                    status  = 400 ).
  ENDMETHOD.

  METHOD client_is_handed_on.
    DATA(page) = answer_to( NEW #( client = `100` ) )->text.
    cl_abap_unit_assert=>assert_char_cp( act = page
                                         exp = `*href="?sap-client=100&amp;part=style"*` ).
    cl_abap_unit_assert=>assert_char_cp( act = page
                                         exp = `*src="?sap-client=100&amp;part=script"*` ).
  ENDMETHOD.

  METHOD wrong_client_is_left_out.
    LOOP AT VALUE string_table( ( `1000` )
                                ( `-1` )
                                ( `1 0` )
                                ( `1"><script>` ) ) INTO DATA(client).
      cl_abap_unit_assert=>assert_equals( act = answer_to( NEW #( client = client ) )->text
                                          exp = lcl_page=>document( )
                                          msg = client ).
    ENDLOOP.
  ENDMETHOD.

  METHOD long_state_is_refused.
    assert_refused( request = NEW #( method = `POST`
                                     part   = `section`
                                     number = `1`
                                     state  = repeat( val = `7`
                                                      occ = 100001 ) )
                    status  = 413 ).
  ENDMETHOD.

  METHOD failure_is_not_a_success.
    DATA(response) = answer_to( request = NEW #( part = `script` )
                                breaks  = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = response->status
                                        exp = 500 ).
    cl_abap_unit_assert=>assert_equals( act = response->header( `cache-control` )
                                        exp = `no-store` ).
  ENDMETHOD.

ENDCLASS.
