CLASS zabapdoc_cl_adoc_checks DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_record,
             format    TYPE string,
             number    TYPE string,
             currency  TYPE string,
             net       TYPE p LENGTH 16 DECIMALS 2,
             tax       TYPE p LENGTH 16 DECIMALS 2,
             gross     TYPE p LENGTH 16 DECIMALS 2,
             positions TYPE i,
             bytes     TYPE i,
           END OF ty_record,
           ty_records TYPE STANDARD TABLE OF ty_record WITH EMPTY KEY,
           BEGIN OF ty_issue,
             format   TYPE string,
             severity TYPE string,
             code     TYPE string,
           END OF ty_issue,
           ty_issues TYPE STANDARD TABLE OF ty_issue WITH EMPTY KEY.

    "! Compare the values of documents with a reference: E is a blocking mismatch, W an unknown byte count.
    CLASS-METHODS compare
      IMPORTING
        reference     TYPE ty_record
        documents     TYPE ty_records
        max_bytes     TYPE i DEFAULT 10485760
      RETURNING
        VALUE(issues) TYPE ty_issues.
ENDCLASS.

CLASS zabapdoc_cl_adoc_checks IMPLEMENTATION.
  METHOD compare.
    IF documents IS INITIAL.
      INSERT VALUE #( severity = `E` code = `NO_DOCUMENTS` ) INTO TABLE issues.
    ENDIF.
    IF reference-number IS INITIAL OR reference-currency IS INITIAL OR reference-positions <= 0
        OR reference-net + reference-tax <> reference-gross.
      INSERT VALUE #( severity = `E` code = `REFERENCE` ) INTO TABLE issues.
    ENDIF.
    LOOP AT documents INTO DATA(item).
      IF item-format IS INITIAL OR item-number IS INITIAL OR item-number <> reference-number.
        INSERT VALUE #( format = item-format severity = `E` code = `IDENTITY` ) INTO TABLE issues.
      ENDIF.
      IF item-currency <> reference-currency.
        INSERT VALUE #( format = item-format severity = `E` code = `CURRENCY` ) INTO TABLE issues.
      ENDIF.
      IF item-net + item-tax <> item-gross OR item-gross <> reference-gross
          OR item-net <> reference-net OR item-tax <> reference-tax.
        INSERT VALUE #( format = item-format severity = `E` code = `TOTALS` ) INTO TABLE issues.
      ENDIF.
      IF item-positions <> reference-positions.
        INSERT VALUE #( format = item-format severity = `E` code = `POSITIONS` ) INTO TABLE issues.
      ENDIF.
      IF item-bytes > max_bytes OR item-bytes < 0.
        INSERT VALUE #( format = item-format severity = `E` code = `SIZE` ) INTO TABLE issues.
      ELSEIF item-bytes = 0.
        INSERT VALUE #( format = item-format severity = `W` code = `UNKNOWN_SIZE` ) INTO TABLE issues.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
