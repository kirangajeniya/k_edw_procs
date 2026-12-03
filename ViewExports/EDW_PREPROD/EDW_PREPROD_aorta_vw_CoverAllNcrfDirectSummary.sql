
CREATE VIEW [aorta].[vw_CoverAllNcrfDirectSummary]
AS
    SELECT  DISTINCT 'R' AS [ID] ,
            pol.RISK_STATE AS [STATE_CODE] ,
            iso.Insurer_Code AS [COMPANY_CODE] ,
			iso.EDW_Code AS [EDW_Insurer_Code] ,
			iso.INSURER_SHORT_CODE AS [INSURER_SHORT_CODE],
            NULL AS [ACCT_YEAR] ,
            NULL AS [ACCT_MONTH] ,
            '3' AS [CLASS_CODE] ,
            CASE pol.RISK_STATE
              WHEN 'NC' THEN sur.TRANSACTION_FEE
              ELSE 0
            END AS [AMOUNT] ,
            'CA51' AS [LINE_CODE] ,
			pol.ENTITY_REFERENCE , 
			pol.DISPLAY_POLICY_NUMBER AS [POLICY_NUMBER],
			pol.DATE_CREATED ,
			pol.DATE_MODIFIED ,
			pol.DATE_DELETED ,
			pol.EFFECTIVE_DATE ,
			pol.EXPIRATION_DATE ,
			pol.CANCEL_DATE ,
			pol.BOOKING_DATE
    FROM    AW_SRC.ca.RT_MIS_QUOTE_POLICIES pol
            INNER JOIN EDW_PREPROD.dbo.LOOKUP_STAT_INSURER_FEIN_NAIC_ISO_ISS iso ON pol.COMPANY_NAME = iso.Insurer_Name COLLATE DATABASE_DEFAULT
			INNER JOIN AW_SRC.ca.MIS_COVERAGES mco ON pol.ENTITY_REFERENCE = mco.MCO_POLICY_REFERENCE
			INNER JOIN AW_SRC.ca.rt_mis_surcharges sur ON pol.ENTITY_REFERENCE = sur.ENTITY_REFERENCE
	WHERE name like 'NCCALRS%'

