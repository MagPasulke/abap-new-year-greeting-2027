"! <p class="shorttext synchronized" lang="en">/n2027 - New Year Greeting</p>
"! A New Year film from a single class. ABAP computes the flight of a swarm, lcl_film,
"! and the browser draws it, lcl_browser. This class answers the questions of the browser.
CLASS zcl_new_year_greeting DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_http_service_extension.

  PROTECTED SECTION.
  PRIVATE SECTION.
    "! Characters. A section hands about a quarter of this to the next one
    CONSTANTS longest_state TYPE i VALUE 100000.

    METHODS answer
      IMPORTING
        request  TYPE REF TO if_web_http_request
        response TYPE REF TO if_web_http_response
      RAISING
        cx_web_message_error.

    "! Computes the next seconds of the film. The service remembers nothing: the browser
    "! brings the state of the section before.
    METHODS answer_section
      IMPORTING
        request  TYPE REF TO if_web_http_request
        response TYPE REF TO if_web_http_response
      RAISING
        cx_web_message_error.

    "! @parameter result | Number of the wanted section, or -1 if it is none
    METHODS number_of
      IMPORTING
        request       TYPE REF TO if_web_http_request
      RETURNING
        VALUE(result) TYPE i
      RAISING
        cx_web_message_error.

    "! What comes with the address is never trusted, so only digits get through
    "! @parameter result | One to three digits, or nothing
    METHODS digits_from
      IMPORTING
        request       TYPE REF TO if_web_http_request
        field         TYPE string
      RETURNING
        VALUE(result) TYPE string
      RAISING
        cx_web_message_error.

    METHODS send
      IMPORTING
        response TYPE REF TO if_web_http_response
        type     TYPE string
        text     TYPE string
      RAISING
        cx_web_message_error.

    METHODS refuse
      IMPORTING
        response TYPE REF TO if_web_http_response
        code     TYPE i
        reason   TYPE string.
ENDCLASS.



CLASS zcl_new_year_greeting IMPLEMENTATION.

  METHOD if_http_service_extension~handle_request.
    TRY.
        answer( request  = request
                response = response ).
      CATCH cx_web_message_error.
        refuse( response = response
                code     = 500
                reason   = `Internal Server Error` ).
    ENDTRY.
  ENDMETHOD.


  METHOD answer.
    DATA(part) = request->get_form_field( `part` ).
    DATA(allowed) = COND string( WHEN part = `section` THEN `POST` ELSE `GET` ).

    response->set_header_fields( lcl_page=>headers( ) ).
    IF request->get_method( ) <> allowed.
      response->set_header_field( i_name  = `allow`
                                  i_value = allowed ).
      refuse( response = response
              code     = 405
              reason   = `Method Not Allowed` ).
      RETURN.
    ENDIF.

    CASE part.
      WHEN ``.
        send( response = response
              type     = `text/html`
              text     = lcl_page=>document( digits_from( request = request
                                                          field   = `sap-client` ) ) ).
      WHEN `style`.
        send( response = response
              type     = `text/css`
              text     = lcl_page=>style( ) ).
      WHEN `script`.
        send( response = response
              type     = `text/javascript`
              text     = lcl_browser=>script( ) ).
      WHEN `source`.
        send( response = response
              type     = `text/plain`
              text     = lcl_film=>source( ) ).
      WHEN `header`.
        send( response = response
              type     = `application/json`
              text     = lcl_film=>header( ) ).
      WHEN `section`.
        answer_section( request  = request
                        response = response ).
      WHEN OTHERS.
        refuse( response = response
                code     = 404
                reason   = `Not Found` ).
    ENDCASE.
  ENDMETHOD.


  METHOD answer_section.
    " Computing takes time, so only our own page may ask for it. Old browsers do not say where they come from.
    DATA(origin) = request->get_header_field( `sec-fetch-site` ).
    IF origin <> `` AND origin <> `same-origin`.
      refuse( response = response
              code     = 403
              reason   = `Forbidden` ).
      RETURN.
    ENDIF.

    DATA(state) = request->get_text( ).
    IF strlen( state ) > longest_state.
      refuse( response = response
              code     = 413
              reason   = `Payload Too Large` ).
      RETURN.
    ENDIF.

    TRY.
        DATA(section) = lcl_film=>section( number = number_of( request )
                                           state  = state ).
      CATCH lcx_film.
        refuse( response = response
                code     = 400
                reason   = `Bad Request` ).
        RETURN.
    ENDTRY.

    DATA(next_state) = escape( val    = section-state
                               format = cl_abap_format=>e_json_string ).
    send( response = response
          type     = `application/json`
          text     = |\{"content":{ section-content },"state":"{ next_state }"\}| ).
  ENDMETHOD.


  METHOD number_of.
    DATA(digits) = digits_from( request = request
                                field   = `number` ).
    result = COND #( WHEN digits IS INITIAL
                     THEN -1
                     ELSE CONV i( digits ) ).
  ENDMETHOD.


  METHOD digits_from.
    DATA(value) = request->get_form_field( field ).
    IF strlen( value ) BETWEEN 1 AND 3 AND value CO `0123456789`.
      result = value.
    ENDIF.
  ENDMETHOD.


  METHOD send.
    response->set_status( 200 ).
    response->set_header_field( i_name  = `content-type`
                                i_value = |{ type }; charset=utf-8| ).
    response->set_text( text ).
    response->set_compression( ).
  ENDMETHOD.


  METHOD refuse.
    TRY.
        response->set_status( i_code   = code
                              i_reason = reason ).
        response->set_header_field( i_name  = `cache-control`
                                    i_value = `no-store` ).
      CATCH cx_web_message_error.
        " Without a working message object there is nobody left to talk to
        RETURN.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
