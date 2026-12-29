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
           ty_records TYPE STANDARD TABLE OF ty_record WITH DEFAULT KEY,
           BEGIN OF ty_issue,
             format   TYPE string,
             severity TYPE string,
             code     TYPE string,
           END OF ty_issue,
           ty_issues TYPE STANDARD TABLE OF ty_issue WITH DEFAULT KEY.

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
      DATA temp20 TYPE zabapdoc_cl_adoc_checks=>ty_issue.
      CLEAR temp20.
      temp20-severity = `E`.
      temp20-code = `NO_DOCUMENTS`.
      INSERT temp20 INTO TABLE issues.
    ENDIF.
    IF reference-number IS INITIAL OR reference-currency IS INITIAL OR reference-positions <= 0
        OR reference-net + reference-tax <> reference-gross.
      DATA temp21 TYPE zabapdoc_cl_adoc_checks=>ty_issue.
      CLEAR temp21.
      temp21-severity = `E`.
      temp21-code = `REFERENCE`.
      INSERT temp21 INTO TABLE issues.
    ENDIF.
    DATA item LIKE LINE OF documents.
    LOOP AT documents INTO item.
      IF item-format IS INITIAL OR item-number IS INITIAL OR item-number <> reference-number.
        DATA temp22 TYPE zabapdoc_cl_adoc_checks=>ty_issue.
        CLEAR temp22.
        temp22-format = item-format.
        temp22-severity = `E`.
        temp22-code = `IDENTITY`.
        INSERT temp22 INTO TABLE issues.
      ENDIF.
      IF item-currency <> reference-currency.
        DATA temp23 TYPE zabapdoc_cl_adoc_checks=>ty_issue.
        CLEAR temp23.
        temp23-format = item-format.
        temp23-severity = `E`.
        temp23-code = `CURRENCY`.
        INSERT temp23 INTO TABLE issues.
      ENDIF.
      IF item-net + item-tax <> item-gross OR item-gross <> reference-gross
          OR item-net <> reference-net OR item-tax <> reference-tax.
        DATA temp24 TYPE zabapdoc_cl_adoc_checks=>ty_issue.
        CLEAR temp24.
        temp24-format = item-format.
        temp24-severity = `E`.
        temp24-code = `TOTALS`.
        INSERT temp24 INTO TABLE issues.
      ENDIF.
      IF item-positions <> reference-positions.
        DATA temp25 TYPE zabapdoc_cl_adoc_checks=>ty_issue.
        CLEAR temp25.
        temp25-format = item-format.
        temp25-severity = `E`.
        temp25-code = `POSITIONS`.
        INSERT temp25 INTO TABLE issues.
      ENDIF.
      IF item-bytes > max_bytes OR item-bytes < 0.
        DATA temp26 TYPE zabapdoc_cl_adoc_checks=>ty_issue.
        CLEAR temp26.
        temp26-format = item-format.
        temp26-severity = `E`.
        temp26-code = `SIZE`.
        INSERT temp26 INTO TABLE issues.
      ELSEIF item-bytes = 0.
        DATA temp27 TYPE zabapdoc_cl_adoc_checks=>ty_issue.
        CLEAR temp27.
        temp27-format = item-format.
        temp27-severity = `W`.
        temp27-code = `UNKNOWN_SIZE`.
        INSERT temp27 INTO TABLE issues.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
