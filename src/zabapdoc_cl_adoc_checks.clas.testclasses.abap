CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS scenario FOR TESTING.
    METHODS byte_count FOR TESTING.
    METHODS no_documents FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD scenario.
    DATA ref TYPE zabapdoc_cl_adoc_checks=>ty_record.
    CLEAR ref.
    ref-format = `XML`.
    ref-number = `42`.
    ref-currency = `EUR`.
    ref-net = 100.
    ref-tax = 19.
    ref-gross = 119.
    ref-positions = 1.
    ref-bytes = 400.
    DATA temp1 TYPE zabapdoc_cl_adoc_checks=>ty_records.
    CLEAR temp1.
    INSERT ref INTO TABLE temp1.
    DATA found TYPE zabapdoc_cl_adoc_checks=>ty_issues.
    found = zabapdoc_cl_adoc_checks=>compare( reference = ref documents = temp1 ).
    cl_abap_unit_assert=>assert_initial( found ).
    DATA other LIKE ref.
    other = ref.
    other-format = 'PDF'.
    other-tax = 7.
    other-bytes = 999.
    other-currency = 'USD'.
    DATA temp3 TYPE zabapdoc_cl_adoc_checks=>ty_records.
    CLEAR temp3.
    INSERT other INTO TABLE temp3.
    found = zabapdoc_cl_adoc_checks=>compare( reference = ref documents = temp3 max_bytes = 500 ).
    cl_abap_unit_assert=>assert_equals( act = lines( found ) exp = 3 ).
  ENDMETHOD.

  METHOD byte_count.
    " an unknown byte count is a warning, a negative one an error
    DATA ref TYPE zabapdoc_cl_adoc_checks=>ty_record.
    CLEAR ref.
    ref-format = `PDF`.
    ref-number = `42`.
    ref-currency = `EUR`.
    ref-net = 100.
    ref-tax = 19.
    ref-gross = 119.
    ref-positions = 1.
    DATA temp5 TYPE zabapdoc_cl_adoc_checks=>ty_records.
    CLEAR temp5.
    INSERT ref INTO TABLE temp5.
    DATA found TYPE zabapdoc_cl_adoc_checks=>ty_issues.
    found = zabapdoc_cl_adoc_checks=>compare( reference = ref documents = temp5 ).
    cl_abap_unit_assert=>assert_equals( act = lines( found ) exp = 1 ).
    FIELD-SYMBOLS <temp7> LIKE LINE OF found.
    DATA temp8 LIKE sy-tabix.
    temp8 = sy-tabix.
    READ TABLE found INDEX 1 ASSIGNING <temp7>.
    sy-tabix = temp8.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp7>-severity exp = `W` ).
    FIELD-SYMBOLS <temp9> LIKE LINE OF found.
    DATA temp10 LIKE sy-tabix.
    temp10 = sy-tabix.
    READ TABLE found INDEX 1 ASSIGNING <temp9>.
    sy-tabix = temp10.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp9>-code exp = `UNKNOWN_SIZE` ).
    ref-bytes = -1.
    DATA temp11 TYPE zabapdoc_cl_adoc_checks=>ty_records.
    CLEAR temp11.
    INSERT ref INTO TABLE temp11.
    found = zabapdoc_cl_adoc_checks=>compare( reference = ref documents = temp11 ).
    cl_abap_unit_assert=>assert_equals( act = lines( found ) exp = 1 ).
    FIELD-SYMBOLS <temp13> LIKE LINE OF found.
    DATA temp14 LIKE sy-tabix.
    temp14 = sy-tabix.
    READ TABLE found INDEX 1 ASSIGNING <temp13>.
    sy-tabix = temp14.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp13>-code exp = `SIZE` ).
  ENDMETHOD.

  METHOD no_documents.
    " nothing to compare is no success, and a reference has to add up
    DATA ref TYPE zabapdoc_cl_adoc_checks=>ty_record.
    CLEAR ref.
    ref-number = `42`.
    ref-currency = `EUR`.
    ref-net = 100.
    ref-tax = 19.
    ref-gross = 100.
    ref-positions = 1.
    DATA temp15 TYPE zabapdoc_cl_adoc_checks=>ty_records.
    CLEAR temp15.
    DATA found TYPE zabapdoc_cl_adoc_checks=>ty_issues.
    found = zabapdoc_cl_adoc_checks=>compare( reference = ref documents = temp15 ).
    cl_abap_unit_assert=>assert_equals( act = lines( found ) exp = 2 ).
    FIELD-SYMBOLS <temp16> LIKE LINE OF found.
    DATA temp17 LIKE sy-tabix.
    temp17 = sy-tabix.
    READ TABLE found INDEX 1 ASSIGNING <temp16>.
    sy-tabix = temp17.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp16>-code exp = `NO_DOCUMENTS` ).
    FIELD-SYMBOLS <temp18> LIKE LINE OF found.
    DATA temp19 LIKE sy-tabix.
    temp19 = sy-tabix.
    READ TABLE found INDEX 2 ASSIGNING <temp18>.
    sy-tabix = temp19.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp18>-code exp = `REFERENCE` ).
  ENDMETHOD.
ENDCLASS.
