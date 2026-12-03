
CREATE VIEW [aorta].[vw_CoverAllNcrfDirectDetail]
AS
    SELECT  iso.Insurer_Code AS [COMPANY_CODE] ,
			iso.EDW_Code AS [EDW_Insurer_Code] ,	
			iso.INSURER_SHORT_CODE AS [INSURER_SHORT_CODE],
            '' AS [ACCT YEAR] ,
            '' AS [ACCT MONTH] ,
            'CA51' AS [LINE CODE] ,
            YEAR(pol.EFFECTIVE_DATE) AS [EFF_YEAR] ,
            MONTH(pol.EFFECTIVE_DATE) AS [EFF_MONTH] ,
            pol.DISPLAY_POLICY_NUMBER AS [POLICY_NUMBER] ,
            pol.TOTAL_SURCHARGE AS [AMOUNT] ,
            NULL AS [OPTIONAL],
			pol.ENTITY_REFERENCE , 
			pol.DATE_CREATED ,
			pol.DATE_MODIFIED ,
			pol.DATE_DELETED ,
			pol.EFFECTIVE_DATE ,
			pol.EXPIRATION_DATE ,
			pol.CANCEL_DATE ,
			pol.RISK_STATE ,
			pol.BOOKING_DATE
    FROM    AW_SRC.ca.RT_MIS_QUOTE_POLICIES pol
            INNER JOIN EDW_PREPROD.dbo.LOOKUP_STAT_INSURER_FEIN_NAIC_ISO_ISS iso ON pol.COMPANY_NAME = iso.Insurer_Name COLLATE DATABASE_DEFAULT

