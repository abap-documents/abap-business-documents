CLASS zabapdoc_cl_adoc_flow DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES ty_quantity TYPE p LENGTH 12 DECIMALS 3.
    TYPES: BEGIN OF ty_move,
             document TYPE string,
             source   TYPE string,
             line_id  TYPE string,
             quantity TYPE ty_quantity,
           END OF ty_move,
           ty_moves TYPE STANDARD TABLE OF ty_move WITH DEFAULT KEY,
           BEGIN OF ty_balance,
             valid     TYPE abap_bool,
             remaining TYPE ty_quantity,
           END OF ty_balance.

    "! The quantity the recorded moves leave of a source line. Check valid before using remaining.
    CLASS-METHODS balance
      IMPORTING
        source        TYPE string
        line_id       TYPE string
        capacity      TYPE ty_quantity
        moves         TYPE ty_moves
      RETURNING
        VALUE(result) TYPE ty_balance.
ENDCLASS.

CLASS zabapdoc_cl_adoc_flow IMPLEMENTATION.
  METHOD balance.
    DATA seen TYPE SORTED TABLE OF string WITH UNIQUE KEY table_line.
    IF source IS INITIAL OR line_id IS INITIAL OR capacity <= 0.
      RETURN.
    ENDIF.
    DATA left LIKE capacity.
    left = capacity.
    DATA move LIKE LINE OF moves.
    LOOP AT moves INTO move WHERE source = source AND line_id = line_id.
      IF move-document IS INITIAL OR move-document = source OR move-quantity <= 0 OR move-quantity > left.
        RETURN.
      ENDIF.
      INSERT move-document INTO TABLE seen.
      IF sy-subrc <> 0.
        RETURN.
      ENDIF.
      left = left - move-quantity.
    ENDLOOP.
    result-valid = abap_true.
    result-remaining = left.
  ENDMETHOD.
ENDCLASS.
