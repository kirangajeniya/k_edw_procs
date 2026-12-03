
CREATE VIEW [dbo].[DRG_MVD_DW_CITY_STATE_ZIP_COUNTY]
AS
    ( SELECT    d.ZIP_CODE ,
                d.COUNTY ,
                d.CITY ,
                d.STATE ,
                d.ISS_STATE_CODE ,
                d.ISS_TERRITORY_MED ,
                d.ISS_TERRITORY_OTHER ,
                d.ISO_TERRITORY ,
                d.ISO_TERRITORY_MED ,
                ISNULL(ISS_WA_MED_COUNTY_CODE, '98') AS ISS_WA_MED_COUNTY_CODE
      FROM      AW_SRC.darwin.DRG_MVD_DW_CITY_STATE_ZIP_COUNTY d
                LEFT JOIN AW_SRC.static_data.county_fixes c ON d.COUNTY = c.COUNTY
                                                   AND d.STATE = c.STATE
      UNION ALL
      SELECT    ZIP_CODE ,
                COUNTY ,
                CITY ,
                STATE ,
                ISS_STATE_CODE ,
                ISS_TERRITORY_MED ,
                ISS_TERRITORY_OTHER ,
                ISO_TERRITORY ,
                ISO_TERRITORY_MED ,
                ISS_WA_MED_COUNTY_CODE
      FROM      AW_SRC.static_data.DRG_MVD_DW_CITY_STATE_ZIP_COUNTY
    ) 

