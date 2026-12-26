CLASS zabapdoc_cl_adoc_layout DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_block,
             kind       TYPE string,
             content    TYPE string,
             cells      TYPE string_table,
             page_break TYPE abap_bool,
           END OF ty_block,
           ty_blocks TYPE STANDARD TABLE OF ty_block WITH DEFAULT KEY.

    "! Check that every block has its content and every row the cells of its header (one to eight).
    CLASS-METHODS valid
      IMPORTING
        blocks    TYPE ty_blocks
      RETURNING
        VALUE(ok) TYPE abap_bool.
ENDCLASS.

CLASS zabapdoc_cl_adoc_layout IMPLEMENTATION.
  METHOD valid.
    DATA columns TYPE i.
    IF blocks IS INITIAL.
      RETURN.
    ENDIF.
    DATA block LIKE LINE OF blocks.
    LOOP AT blocks INTO block.
      CASE block-kind.
        WHEN 'heading' OR 'paragraph'.
          IF block-content IS INITIAL OR block-cells IS NOT INITIAL.
            RETURN.
          ENDIF.
          CLEAR columns.
        WHEN 'header'.
          columns = lines( block-cells ).
          IF columns < 1 OR columns > 8.
            RETURN.
          ENDIF.
        WHEN 'row'.
          IF columns = 0 OR lines( block-cells ) <> columns.
            RETURN.
          ENDIF.
        WHEN OTHERS.
          RETURN.
      ENDCASE.
    ENDLOOP.
    ok = abap_true.
  ENDMETHOD.
ENDCLASS.
