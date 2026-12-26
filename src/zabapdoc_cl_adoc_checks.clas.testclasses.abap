CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS scenario FOR TESTING.
    METHODS byte_count FOR TESTING.
    METHODS no_documents FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD scenario.
    DATA ref TYPE zabapdoc_cl_adoc_checks=>ty_record.
    ref = VALUE #( format = `XML` number = `42` currency = `EUR`
      net = 100 tax = 19 gross = 119 positions = 1 bytes = 400 ).
    DATA(found) = zabapdoc_cl_adoc_checks=>compare( reference = ref documents = VALUE #( ( ref ) ) ).
    cl_abap_unit_assert=>assert_initial( found ).
    DATA(other) = ref.
    other-format = 'PDF'.
    other-tax = 7.
    other-bytes = 999.
    other-currency = 'USD'.
    found = zabapdoc_cl_adoc_checks=>compare( reference = ref documents = VALUE #( ( other ) ) max_bytes = 500 ).
    cl_abap_unit_assert=>assert_equals( act = lines( found ) exp = 3 ).
  ENDMETHOD.

  METHOD byte_count.
    " an unknown byte count is a warning, a negative one an error
    DATA ref TYPE zabapdoc_cl_adoc_checks=>ty_record.
    ref = VALUE #( format = `PDF` number = `42` currency = `EUR` net = 100 tax = 19 gross = 119 positions = 1 ).
    DATA(found) = zabapdoc_cl_adoc_checks=>compare( reference = ref documents = VALUE #( ( ref ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( found ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = found[ 1 ]-severity exp = `W` ).
    cl_abap_unit_assert=>assert_equals( act = found[ 1 ]-code exp = `UNKNOWN_SIZE` ).
    ref-bytes = -1.
    found = zabapdoc_cl_adoc_checks=>compare( reference = ref documents = VALUE #( ( ref ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( found ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = found[ 1 ]-code exp = `SIZE` ).
  ENDMETHOD.

  METHOD no_documents.
    " nothing to compare is no success, and a reference has to add up
    DATA ref TYPE zabapdoc_cl_adoc_checks=>ty_record.
    ref = VALUE #( number = `42` currency = `EUR` net = 100 tax = 19 gross = 100 positions = 1 ).
    DATA(found) = zabapdoc_cl_adoc_checks=>compare( reference = ref documents = VALUE #( ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( found ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = found[ 1 ]-code exp = `NO_DOCUMENTS` ).
    cl_abap_unit_assert=>assert_equals( act = found[ 2 ]-code exp = `REFERENCE` ).
  ENDMETHOD.
ENDCLASS.
