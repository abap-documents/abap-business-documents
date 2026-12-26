CLASS zabapdoc_cl_adoc_brand DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_profile,
             name        TYPE string,
             primary     TYPE string,
             accent      TYPE string,
             font        TYPE string,
             size        TYPE i,
             margin      TYPE i,
             header      TYPE string,
             footer      TYPE string,
             logo        TYPE xstring,
             table_style TYPE string,
           END OF ty_profile.

    "! A color is # and six hexadecimal digits.
    CLASS-METHODS valid_color
      IMPORTING
        color     TYPE string
      RETURNING
        VALUE(ok) TYPE abap_bool.

    "! Check name, colors, font, type size (8 to 24), margin (5 to 40) and logo size (250000 bytes) of a profile.
    CLASS-METHODS valid
      IMPORTING
        profile   TYPE ty_profile
      RETURNING
        VALUE(ok) TYPE abap_bool.

    "! The profile Classic, Modern, Industrial, Minimal or Corporate. Any other name returns an initial profile.
    CLASS-METHODS theme
      IMPORTING
        name           TYPE string
      RETURNING
        VALUE(profile) TYPE ty_profile.
ENDCLASS.

CLASS zabapdoc_cl_adoc_brand IMPLEMENTATION.
  METHOD valid_color.
    IF strlen( color ) = 7 AND color(1) = '#' AND color+1 CO '0123456789ABCDEFabcdef'.
      ok = abap_true.
    ENDIF.
  ENDMETHOD.

  METHOD valid.
    IF profile-name IS NOT INITIAL AND valid_color( profile-primary ) = abap_true
        AND valid_color( profile-accent ) = abap_true AND profile-size BETWEEN 8 AND 24
        AND profile-margin BETWEEN 5 AND 40 AND xstrlen( profile-logo ) <= 250000
        AND ( profile-font = 'Arial' OR profile-font = 'Georgia' OR profile-font = 'Verdana' ).
      ok = abap_true.
    ENDIF.
  ENDMETHOD.

  METHOD theme.
    CLEAR profile.
    profile-name = name.
    profile-font = `Arial`.
    profile-size = 11.
    profile-margin = 18.
    profile-table_style = `lined`.
    CASE name.
      WHEN 'Classic'.
        profile-primary = '#243653'.
        profile-accent = '#995427'.
        profile-font = 'Georgia'.
      WHEN 'Modern'.
        profile-primary = '#164758'.
        profile-accent = '#087867'.
        profile-table_style = 'striped'.
      WHEN 'Industrial'.
        profile-primary = '#303947'.
        profile-accent = '#B54209'.
        profile-font = 'Verdana'.
      WHEN 'Minimal'.
        profile-primary = '#222222'.
        profile-accent = '#545454'.
        profile-table_style = 'plain'.
      WHEN 'Corporate'.
        profile-primary = '#123476'.
        profile-accent = '#6040AC'.
      WHEN OTHERS.
        CLEAR profile.
    ENDCASE.
  ENDMETHOD.
ENDCLASS.
