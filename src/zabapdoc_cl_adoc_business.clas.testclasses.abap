CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS outputs FOR TESTING.
    METHODS word_special_characters FOR TESTING.
    METHODS quotation_validity FOR TESTING.
    METHODS missing_reference FOR TESTING.
    METHODS header_of_every_brand FOR TESTING.
    METHODS self_billed_credit FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD word_special_characters.
    " the Word document shows a name as it is: abap-docx escapes the text of a paragraph itself
    DATA(invoice) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    invoice-buyer-name = `Smith & Sons <Ltd>`.
    DATA(bundle) = zabapdoc_cl_adoc_business=>render( invoice ).
    DATA(text) = zabapdoc_cl_adoc_docx=>read( bundle-word )->text( ).
    cl_abap_unit_assert=>assert_true( xsdbool( text CS `Smith & Sons <Ltd>` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( text CS `&amp;` OR text CS `&lt;` ) ).
  ENDMETHOD.

  METHOD quotation_validity.
    " a quotation names its validity date - and no date when it has none
    DATA(quote) = zabapdoc_cl_adoc_business=>from_invoice( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    quote-kind = 'QUOTE'.
    quote-due = `20270214`.
    DATA(files) = zabapdoc_cl_adoc_business=>compose( quote ).
    DATA(text) = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    cl_abap_unit_assert=>assert_true( xsdbool( text CS `Valid until 2027-02-14` ) ).
    CLEAR quote-due.
    files = zabapdoc_cl_adoc_business=>compose( quote ).
    text = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    cl_abap_unit_assert=>assert_false( xsdbool( text CS `Valid until` ) ).
  ENDMETHOD.

  METHOD missing_reference.
    " the line of date and order names what the document has, and no empty part
    DATA(order) = zabapdoc_cl_adoc_business=>from_invoice( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    order-kind = 'ORDER'.
    order-issued = `20270214`.
    order-buyer_order = `PO-7`.
    DATA(files) = zabapdoc_cl_adoc_business=>compose( order ).
    DATA(text) = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    cl_abap_unit_assert=>assert_true( xsdbool( text CS `2027-02-14 / PO-7` ) ).
    CLEAR order-buyer_order.
    files = zabapdoc_cl_adoc_business=>compose( order ).
    text = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    cl_abap_unit_assert=>assert_true( xsdbool( text CS `2027-02-14` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( text CS `2027-02-14 /` ) ).
    order-buyer_order = `PO-7`.
    CLEAR order-issued.
    files = zabapdoc_cl_adoc_business=>compose( order ).
    text = zabapdoc_cl_adoc_docx=>read( files-word )->text( ).
    cl_abap_unit_assert=>assert_true( xsdbool( text CS `PO-7` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( text CS `0000-00-00` ) ).
  ENDMETHOD.

  METHOD header_of_every_brand.
    " header and footer without a complete profile: the PDF has both, as the Word document
    DATA(invoice) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    DATA(plain) = zabapdoc_cl_adoc_business=>render( invoice ).
    DATA(branded) = zabapdoc_cl_adoc_business=>render( invoice = invoice brand = VALUE #( header = `Example Works` ) ).
    DATA(text) = zabapdoc_cl_adoc_docx=>read( branded-word )->text( ).
    cl_abap_unit_assert=>assert_true( xsdbool( text CS `Example Works` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( xstrlen( branded-pdf ) > xstrlen( plain-pdf ) ) ).
  ENDMETHOD.

  METHOD self_billed_credit.
    DATA(invoice) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    invoice-type_code = `381`.
    cl_abap_unit_assert=>assert_equals( act = zabapdoc_cl_adoc_business=>from_invoice( invoice )-kind exp = `CREDIT` ).
    invoice-type_code = `261`.
    cl_abap_unit_assert=>assert_equals( act = zabapdoc_cl_adoc_business=>from_invoice( invoice )-kind exp = `CREDIT` ).
  ENDMETHOD.

  METHOD outputs.
    DATA(invoice) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    invoice-number = `BIZ123`.
    invoice-t_line[ 1 ]-quantity = 4.
    DATA(bundle) = zabapdoc_cl_adoc_business=>render( invoice ).
    DATA(parsed) = zabapdoc_cl_adoc_einv=>read( bundle-xml ).
    cl_abap_unit_assert=>assert_equals( act = parsed-totals-due exp = bundle-invoice-totals-due ).
    cl_abap_unit_assert=>assert_char_cp( act = bundle-zpl exp = `*BIZ123*` ).
    cl_abap_unit_assert=>assert_char_cp( act = bundle-html exp = `*BIZ123*` ).
    cl_abap_unit_assert=>assert_char_cp( act = bundle-svg exp = `*<svg*` ).
    cl_abap_unit_assert=>assert_not_initial( bundle-pdf ).
    cl_abap_unit_assert=>assert_char_cp( act = zabapdoc_cl_adoc_docx=>read( bundle-word )->text( ) exp = `*BIZ123*` ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_packing DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS packing FOR TESTING.
ENDCLASS.
CLASS ltcl_packing IMPLEMENTATION.
  METHOD packing.
    DATA(bundle) = zabapdoc_cl_adoc_business=>render( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    DATA(bytes) = zabapdoc_cl_adoc_business=>print_set( files = bundle stamp = `COPY` ).
    DATA(reader) = NEW zabapdoc_cl_adoc_pdf_reader( bytes ).
    cl_abap_unit_assert=>assert_equals( act = reader->page_count( ) exp = 2 ).
    DATA(parsed) = zabapdoc_cl_adoc_einv=>read( bundle-xml ).
    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_einv=>compare( expected = bundle-invoice actual = parsed ) ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_process DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS roundtrip FOR TESTING.
ENDCLASS.
CLASS ltcl_process IMPLEMENTATION.
  METHOD roundtrip.
    DATA(inv) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    DATA(doc) = zabapdoc_cl_adoc_business=>from_invoice( inv ).
    doc-items[ 1 ]-quantity = '1.50'.
    DATA(files) = zabapdoc_cl_adoc_business=>compose(
      doc   = doc
      base  = inv
      brand = zabapdoc_cl_adoc_brand=>theme( `Modern` ) ).
    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_business=>verify( files ) ).
    files-invoice-totals-gross_total = 1.
    cl_abap_unit_assert=>assert_not_initial( zabapdoc_cl_adoc_business=>verify( files ) ).
    doc-kind = 'QUOTE'.
    files = zabapdoc_cl_adoc_business=>compose( doc ).
    cl_abap_unit_assert=>assert_initial( files-xml ).
    cl_abap_unit_assert=>assert_char_cp( act = files-html exp = `*Quotation*` ).
    doc-kind = 'DELIVERY'.
    files = zabapdoc_cl_adoc_business=>compose( doc ).
    cl_abap_unit_assert=>assert_initial( files-word ).
    cl_abap_unit_assert=>assert_not_initial( files-pdf ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_successor DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS successor FOR TESTING.
    METHODS credit_of_an_invoice FOR TESTING.
ENDCLASS.
CLASS ltcl_successor IMPLEMENTATION.
  METHOD successor.
    DATA(src) = zabapdoc_cl_adoc_business=>from_invoice( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    src-kind = 'QUOTE'.
    DATA(next_doc) = zabapdoc_cl_adoc_business=>successor( source = src kind = 'ORDER' number = 'SO-19' ).
    cl_abap_unit_assert=>assert_equals( act = next_doc-reference exp = src-number ).
    cl_abap_unit_assert=>assert_equals( act = next_doc-items exp = src-items ).
    cl_abap_unit_assert=>assert_initial(
      zabapdoc_cl_adoc_business=>successor( source = src kind = 'CREDIT' number = 'C1' ) ).
    DATA(out) = zabapdoc_cl_adoc_business=>compose( src ).
    cl_abap_unit_assert=>assert_true( xsdbool( out-html CS 'Quotation total' ) ).
  ENDMETHOD.

  METHOD credit_of_an_invoice.
    " the credit note names the invoice with its date (BT-25, BT-26), in the XML too
    DATA(src) = zabapdoc_cl_adoc_business=>from_invoice( zabapdoc_cl_adoc_einv_demo=>invoice( ) ).
    CLEAR src-preceding.
    src-issued = `20270214`.
    DATA(credit) = zabapdoc_cl_adoc_business=>successor( source = src kind = `CREDIT` number = `C1` ).
    credit-issued = `20270301`.
    DATA(files) = zabapdoc_cl_adoc_business=>compose( credit ).
    DATA(parsed) = zabapdoc_cl_adoc_einv=>read( files-xml ).
    cl_abap_unit_assert=>assert_equals( act = lines( parsed-t_preceding ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = parsed-t_preceding[ 1 ]-number exp = src-number ).
    cl_abap_unit_assert=>assert_equals( act = parsed-t_preceding[ 1 ]-issue_date exp = `20270214` ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_ledger DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS ledger FOR TESTING.
ENDCLASS.
CLASS ltcl_ledger IMPLEMENTATION.
  METHOD ledger.
    DATA(price) = zabapdoc_cl_adoc_business=>price_for(
      quantity = 10
      discount = 5
      tiers    = VALUE #( ( minimum = 1 price = 100 ) ( minimum = 10 price = 80 ) ) ).
    cl_abap_unit_assert=>assert_equals( act = price exp = 76 ).
    DATA(balance) = zabapdoc_cl_adoc_business=>settle( total = 100 paid = 90 credited = 15 ).
    cl_abap_unit_assert=>assert_equals( act = balance-credit exp = 5 ).
    DATA(src) = VALUE zabapdoc_cl_adoc_business=>ty_document(
      number = 'S1'
      items  = VALUE #( ( id = '1' quantity = 5 unit = 'C62' ) ) ).
    DATA(rest) = zabapdoc_cl_adoc_business=>remaining(
      source  = src
      shipped = VALUE #( ( id = '1' quantity = 2 unit = 'C62' ) ( id = '1' quantity = 1 unit = 'C62' ) ) ).
    cl_abap_unit_assert=>assert_equals( act = rest-items[ 1 ]-quantity exp = 2 ).
    cl_abap_unit_assert=>assert_initial( zabapdoc_cl_adoc_business=>remaining(
      source  = src
      shipped = VALUE #( ( id = '1' quantity = 6 unit = 'C62' ) ) ) ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_refs DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS refs FOR TESTING.
ENDCLASS.
CLASS ltcl_refs IMPLEMENTATION.
  METHOD refs.
    DATA source TYPE zabapdoc_cl_adoc_business=>ty_document.
    source-kind = 'ORDER'.
    source-number = 'SO'.
    source-buyer_order = 'PO'.
    DATA(delivery) = zabapdoc_cl_adoc_business=>successor( source = source kind = `DELIVERY` number = `D` ).
    DATA(inv) = zabapdoc_cl_adoc_business=>successor( source = delivery kind = `INVOICE` number = `I` ).
    cl_abap_unit_assert=>assert_equals( act = inv-sales_order exp = 'SO' ).
    cl_abap_unit_assert=>assert_equals( act = inv-buyer_order exp = 'PO' ).
    cl_abap_unit_assert=>assert_equals( act = inv-shipment exp = 'D' ).
  ENDMETHOD.
ENDCLASS.
