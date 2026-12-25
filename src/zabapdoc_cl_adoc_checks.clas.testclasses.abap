CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS scenario FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD scenario.
    DATA ref TYPE zabapdoc_cl_adoc_checks=>ty_record.
    ref = VALUE #( format = `XML` number = `42` net = 100 tax = 19 gross = 119 currency = `EUR` positions = 1 bytes = 400 ).
    DATA(found) = zabapdoc_cl_adoc_checks=>compare( reference = ref documents = VALUE #( ( ref ) ) ).
    cl_abap_unit_assert=>assert_initial( found ).
    DATA(other) = ref.
    other-format = 'PDF'. other-tax = 7. other-bytes = 999. other-currency = 'USD'.
    found = zabapdoc_cl_adoc_checks=>compare( reference = ref documents = VALUE #( ( other ) ) max_bytes = 500 ).
    cl_abap_unit_assert=>assert_equals( act = lines( found ) exp = 3 ).
  ENDMETHOD.
ENDCLASS.
