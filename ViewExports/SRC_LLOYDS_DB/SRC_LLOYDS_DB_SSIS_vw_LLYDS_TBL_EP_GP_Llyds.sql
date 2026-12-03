
CREATE VIEW [SSIS].[vw_LLYDS_TBL_EP_GP_Llyds]
AS
    /*****************************************************************************
	**		Name:	SSIS.vw_LLYDS_TBL_EP_GP_Llyds
	**		Desc:	Consolidated view for Lloyds earnings
	**		Tables:  
	**			
	**			
	**	 		
	**
	**		Date:		Author:							Description:
	**		----------	------------					---------------------------------------
	**		02/01/2011	Rohit Motiani and Paul Creedon	Initial Version
	**		08/08/2011  Rohit Motiani					Added Genius Policies
	**		08/11/2011  Rohit Motiani					Converted assumed query to ANSI SQL
	**		15/10/2012	Simon Assender					Changed RPT_OFF_NAME to RPT_OFF_CD and set values to 10 and 15 for Lloyds and Miami Lloyds Coverholder
	**		02/20/2013	Paul Creedon					Changed Miami Lloyds Coverholder to distribution channel LNDN
	**		08/05/2014	Kevin Broderick					Excluded OB assumed load from REG_EDW and sourcing from Insight.
	**		26/11/2015	Kevin Broderick					Include AWW policies in Genius load
	**		01/07/2019	Kevin Broderick					Add logic to load from src_loyds_db.ssis.tbl_ep_gp_llyds_manual_adjustments
	******************************************************************************/


SELECT  "TBL_EP_GP"."Product Group Name"  COLLATE database_default AS "ProductGroup" , --not sure this is the right column
        'LNDN' AS "DistributionChannel" ,
        'Direct' AS "BusinessType" ,
        CONVERT(VARCHAR(10), NULL) AS "T2Code" ,
        CONVERT(VARCHAR(10), NULL) AS "T9Code" ,
        "TBL_EP_GP"."Product Department Name"  COLLATE database_default AS "Department" ,
        "TBL_EP_GP"."OriginalCurrencyCode"  COLLATE Latin1_General_CI_AI AS "OriginalCurrencyCode" ,
        "TBL_EP_GP"."Policy Number"  COLLATE Latin1_General_CI_AI AS "PolicyNumber" ,
		"TBL_EP_GP"."PolicySectionDetailCode" COLLATE Latin1_General_CI_AI AS "PolicySectionCode" ,
		"TBL_EP_GP"."Policy Number" COLLATE Latin1_General_CI_AI AS "PolicySectionReference" ,
        "TBL_EP_GP"."Policy Status"  COLLATE database_default AS "PolicyStatus" , --"Policy_Status"
        "TBL_EP_GP"."Inception Date" AS InceptionEffectiveDate ,--"Incpetion_Date",
        NULL AS "ActiveDate" , --to be added
        "TBL_EP_GP"."Expiry Date" AS "ExpirationDate" ,
        "TBL_EP_GP"."YOA" AS "YOA" ,
        --YEAR("TBL_EP_GP"."Inception Date") AS "YOA" ,
        "TBL_EP_GP"."RiskLocationCountry"  COLLATE database_default AS "RiskLocationCountry" ,
        "TBL_EP_GP"."Assured Name"  COLLATE database_default AS "AssuredCompany" ,
        SUM("TBL_EP_GP"."Premium (Original)") AS "GrossWrittenPremiumOrig" ,
        SUM("TBL_EP_GP"."Premium (USD)") AS "GrossWrittenPremiumUSD" ,
        SUM("TBL_EP_GP"."Earned Premium (Original)") AS "GrossWrittenPremiumOrigEarned" ,
        SUM("TBL_EP_GP"."Earned Premium (USD)") AS "GrossWrittenPremiumUSDEarned" ,
        SUM("TBL_EP_GP"."Premium (Original)"
            - "TBL_EP_GP"."Earned Premium (Original)") AS "GrossWrittenPremiumOrigUnearned" ,
        SUM("TBL_EP_GP"."Premium (USD)" - "TBL_EP_GP"."Earned Premium (USD)") AS "GrossWrittenPremiumUSDUnearned" ,
        SUM("TBL_EP_GP"."Acquisition Cost (Original)") AS "TotalDeductionsOrig" ,
        SUM("TBL_EP_GP"."Acquisition Cost (USD)") AS "TotalDeductionsUSD" ,
        SUM("TBL_EP_GP"."Earned Acquisition Cost (Original)") AS "TotalDeductionsOrigEarned" ,
        SUM("TBL_EP_GP"."Earned Acquisition Cost (USD)") AS "TotalDeductionsUSDEarned" ,
        SUM("TBL_EP_GP"."Acquisition Cost (Original)"
            - "TBL_EP_GP"."Earned Acquisition Cost (Original)") AS "TotalDeductionsOrigUnearned" ,
        SUM("TBL_EP_GP"."Acquisition Cost (USD)"
            - "TBL_EP_GP"."Earned Acquisition Cost (USD)") AS "TotalDeductionsUSDUnearned" ,
        SUM("TBL_EP_GP"."Premium (Original)"
            + "TBL_EP_GP"."Acquisition Cost (Original)") AS "NetWrittenPremiumOrig" ,
        SUM("TBL_EP_GP"."Net Premium (USD)") AS "NetWrittenPremiumUSD" ,
        SUM("TBL_EP_GP"."Earned Premium (Original)"
            + "TBL_EP_GP"."Earned Acquisition Cost (Original)") AS "NetWrittenPremiumOrigEarned" ,
        SUM("TBL_EP_GP"."Net Earned Premium (USD)") AS "NetWrittenPremiumUSDEarned" ,
        SUM("TBL_EP_GP"."Premium (Original)"
            + "TBL_EP_GP"."Acquisition Cost (Original)"
            - "TBL_EP_GP"."Earned Premium (Original)"
            - "TBL_EP_GP"."Earned Acquisition Cost (Original)") AS "NetWrittenPremiumOrigUnearned" ,
        SUM("TBL_EP_GP"."Net Premium (USD)"
            - "TBL_EP_GP"."Net Earned Premium (USD)") AS "NetWrittenPremiumUSDUnearned" ,
        'OPENBOX' AS "PolicySource" ,
        "TBL_EP_GP".Branch AS "Branch" ,
        CONVERT(VARCHAR(20), "TBL_EP_GP"."AccountingPeriod") COLLATE database_default AS "AccountingPeriod" ,
        "TBL_EP_GP"."Accounting Period Date" AS AccountingDate ,
        CAST (0 AS BIT) AS isProrata
FROM    "EARNINGS"."dbo"."TBL_EP_GP" "TBL_EP_GP"
WHERE   "TBL_EP_GP"."PolicySource" = 'OPENBOX'---OpenBox source
GROUP BY "TBL_EP_GP"."Product Group Name" ,
        "TBL_EP_GP"."Product Department Name" ,
        "TBL_EP_GP"."OriginalCurrencyCode" ,
        "TBL_EP_GP"."Policy Number" ,
		"TBL_EP_GP"."PolicySectionDetailCode" ,
        "TBL_EP_GP"."Policy Status" ,
        "TBL_EP_GP"."Inception Date" ,
        "TBL_EP_GP"."Expiry Date" ,
        "TBL_EP_GP"."YOA" ,
        --YEAR("TBL_EP_GP"."Inception Date") ,
        "TBL_EP_GP"."RiskLocationCountry" ,
        "TBL_EP_GP"."Assured Name" ,
        CONVERT(VARCHAR(20), "TBL_EP_GP"."AccountingPeriod") COLLATE database_default ,
        "TBL_EP_GP".Branch ,
        "TBL_EP_GP"."Accounting Period Date"
UNION ALL
SELECT  "TBL_EP_GP"."Product Group Name"  COLLATE database_default AS "ProductGroup" , --not sure this is the right column
        case tbl_ep_gp.transactionbranchcode when 'snglyd' then 'ASIA' else 'LNDN' end AS "DistributionChannel" ,
        'Direct' AS "BusinessType" ,
        CONVERT(VARCHAR(10), NULL) AS "T2Code" ,
        CONVERT(VARCHAR(10), NULL) AS "T9Code" ,
        "TBL_EP_GP"."Product Department Name"  COLLATE database_default AS "Department" ,
        "TBL_EP_GP"."OriginalCurrencyCode"  COLLATE Latin1_General_CI_AI AS "OriginalCurrencyCode" ,
        "TBL_EP_GP"."Policy Number"  COLLATE Latin1_General_CI_AI AS "PolicyNumber" ,
		"TBL_EP_GP"."PolicySectionDetailCode" COLLATE Latin1_General_CI_AI AS "PolicySectionCode" ,
		CASE 
			WHEN "TBL_EP_GP".Branch in ('AWAC Singapore Lloyds Delta','AWAC Miami Lloyds')
				THEN "TBL_EP_GP"."PolicySectionDetailCode"
			ELSE "TBL_EP_GP"."Policy Number" 
		END COLLATE Latin1_General_CI_AI  AS "PolicySectionReference" ,
        "TBL_EP_GP"."Policy Status"  COLLATE database_default AS "PolicyStatus" , --"Policy_Status"
        "TBL_EP_GP"."Inception Date" AS InceptionEffectiveDate ,--"Incpetion_Date",
        NULL AS "ActiveDate" , --to be added
        "TBL_EP_GP"."Expiry Date" AS "ExpirationDate" ,
        "TBL_EP_GP"."YOA" AS "YOA" ,
        --YEAR("TBL_EP_GP"."Inception Date") AS "YOA" ,
        "TBL_EP_GP"."RiskLocationCountry"  COLLATE database_default AS "RiskLocationCountry" ,
        "TBL_EP_GP"."Assured Name"  COLLATE database_default AS "AssuredCompany" ,
        SUM("TBL_EP_GP"."Premium (Original)") AS "GrossWrittenPremiumOrig" ,
        SUM("TBL_EP_GP"."Premium (USD)") AS "GrossWrittenPremiumUSD" ,
        SUM("TBL_EP_GP"."Earned Premium (Original)") AS "GrossWrittenPremiumOrigEarned" ,
        SUM("TBL_EP_GP"."Earned Premium (USD)") AS "GrossWrittenPremiumUSDEarned" ,
        SUM("TBL_EP_GP"."Premium (Original)"
            - "TBL_EP_GP"."Earned Premium (Original)") AS "GrossWrittenPremiumOrigUnearned" ,
        SUM("TBL_EP_GP"."Premium (USD)" - "TBL_EP_GP"."Earned Premium (USD)") AS "GrossWrittenPremiumUSDUnearned" ,
        SUM("TBL_EP_GP"."Acquisition Cost (Original)") AS "TotalDeductionsOrig" ,
        SUM("TBL_EP_GP"."Acquisition Cost (USD)") AS "TotalDeductionsUSD" ,
        SUM("TBL_EP_GP"."Earned Acquisition Cost (Original)") AS "TotalDeductionsOrigEarned" ,
        SUM("TBL_EP_GP"."Earned Acquisition Cost (USD)") AS "TotalDeductionsUSDEarned" ,
        SUM("TBL_EP_GP"."Acquisition Cost (Original)"
            - "TBL_EP_GP"."Earned Acquisition Cost (Original)") AS "TotalDeductionsOrigUnearned" ,
        SUM("TBL_EP_GP"."Acquisition Cost (USD)"
            - "TBL_EP_GP"."Earned Acquisition Cost (USD)") AS "TotalDeductionsUSDUnearned" ,
        SUM("TBL_EP_GP"."Premium (Original)"
            + "TBL_EP_GP"."Acquisition Cost (Original)") AS "NetWrittenPremiumOrig" ,
        SUM("TBL_EP_GP"."Net Premium (USD)") AS "NetWrittenPremiumUSD" ,
        SUM("TBL_EP_GP"."Earned Premium (Original)"
            + "TBL_EP_GP"."Earned Acquisition Cost (Original)") AS "NetWrittenPremiumOrigEarned" ,
        SUM("TBL_EP_GP"."Net Earned Premium (USD)") AS "NetWrittenPremiumUSDEarned" ,
        SUM("TBL_EP_GP"."Premium (Original)"
            + "TBL_EP_GP"."Acquisition Cost (Original)"
            - "TBL_EP_GP"."Earned Premium (Original)"
            - "TBL_EP_GP"."Earned Acquisition Cost (Original)") AS "NetWrittenPremiumOrigUnearned" ,
        SUM("TBL_EP_GP"."Net Premium (USD)"
            - "TBL_EP_GP"."Net Earned Premium (USD)") AS "NetWrittenPremiumUSDUnearned" ,
        'GENIUS' AS "PolicySource" ,
        "TBL_EP_GP".Branch AS "Branch" ,
        CONVERT(VARCHAR(20), "TBL_EP_GP"."AccountingPeriod") COLLATE database_default AS "AccountingPeriod" ,
        "TBL_EP_GP"."Accounting Period Date" AS AccountingDate ,
        CAST (0 AS BIT)
FROM    "EARNINGS"."dbo"."TBL_EP_GP" "TBL_EP_GP"
WHERE   "TBL_EP_GP"."PolicySource" = 'GENIUS'---Genius
        AND ("TBL_EP_GP"."Branch" IN ('AWAC Singapore Lloyds', 'AWAC Singapore Lloyds Delta','AWAC Miami Lloyds','AWAC Bermuda Lloyds')
			OR TBL_EP_GP.[Policy Number] IN ('C025206/001','C024268/001','C027260/001')
		)
GROUP BY "TBL_EP_GP"."Product Group Name" ,
        case tbl_ep_gp.transactionbranchcode when 'snglyd' then 'ASIA' else 'LNDN' end,
        "TBL_EP_GP"."Product Department Name" ,
        "TBL_EP_GP"."OriginalCurrencyCode" ,
        "TBL_EP_GP"."Policy Number" ,
		"TBL_EP_GP"."PolicySectionDetailCode" ,
        "TBL_EP_GP"."Policy Status" ,
        "TBL_EP_GP"."Inception Date" ,
        "TBL_EP_GP"."Expiry Date" ,
        "TBL_EP_GP"."YOA" ,
        --YEAR("TBL_EP_GP"."Inception Date") ,
        "TBL_EP_GP"."RiskLocationCountry" ,
        "TBL_EP_GP"."Assured Name" ,
        CONVERT(VARCHAR(20), "TBL_EP_GP"."AccountingPeriod") COLLATE database_default ,
        "TBL_EP_GP".Branch ,
        "TBL_EP_GP"."Accounting Period Date"
UNION ALL
SELECT  MC.DIV_NAME COLLATE database_default AS ProductGroup ,
        CASE WHEN MC.RPT_OFF_CD = '10' THEN 'ASIA'
             ELSE 'LNDN'
        END AS DistributionChannel ,
        'Assumed' AS BusinessType ,
        CONVERT(VARCHAR(10), NULL) AS T2Code ,
        CONVERT(VARCHAR(10), NULL) AS T9Code ,
        MC.DEPT_NAME COLLATE database_default AS Department ,
        MAP_ORIGINAL_CURR_ACCTS.TIRS_ORIG_CURR_CD COLLATE Latin1_General_CI_AI AS OriginalCurrencyCode , --to be added
        CASE WHEN MC.PLCY_SRC = 'OPENBOX' THEN MC.CONTRACT_REFERENCE
             ELSE MC.CONTRACT_NBR
        END COLLATE Latin1_General_CI_AI AS PolicyNumber ,
		CASE WHEN MC.PLCY_SRC = 'OPENBOX' THEN MC.CONTRACT_REFERENCE
             ELSE MC.CONTRACT_NBR
        END COLLATE Latin1_General_CI_AI AS PolicySectionCode ,
		CASE WHEN MC.PLCY_SRC = 'OPENBOX' THEN MC.CONTRACT_REFERENCE
             ELSE MC.CONTRACT_NBR
        END COLLATE Latin1_General_CI_AI AS "PolicySectionReference" ,
		MC.CNTRCT_STATUS_NAME  COLLATE database_default AS PolicyStatus ,
        CAST(MC.EFF_DT AS DATETIME) AS InceptionEffectiveDate ,
        CAST(MC.ACTIVE_DT AS DATETIME) AS ActiveDate ,
        CAST(MC.EXP_DT AS DATETIME) AS ExpirationDate ,
        MC.UNDERWRITING_YEAR AS YOA ,
        COALESCE(RISK_LOC_CNTRY, MC.EXPOS_TERR_NAME)  COLLATE database_default AS RISK_LOC_CNTRY ,
        MC.CEDNG_COMPANY_NAME  COLLATE database_default AS AssuredCompany ,
        SUM(WRTN_PREM) AS GrossWrittenPremiumOrig ,
        SUM(WRTN_PREM_USD) AS GrossWrittenPremiumUSD ,
        SUM(WRTN_PREM - UNERND_PREM) AS GrossWrittenPremiumOrigEarned ,
        SUM(WRTN_PREM_USD - UNERND_PREM_BLENDED_USD) AS GrossWrittenPremiumUSDEarned ,
        SUM(UNERND_PREM) AS GrossWrittenPremiumOrigUnearned ,
        SUM(UNERND_PREM_BLENDED_USD) AS GrossWrittenPremiumUSDUnearned ,
        ( -1 ) * SUM(TIRS_ACCT_BRKRG + TAX_NON_REFUND + PREM_TAX + COMM
                     + OVR_COMM + SLDNG_SCL_COMM + OTHR_EXPNS) AS TotalDeductionsOrig ,
        ( -1 ) * SUM(TIRS_ACCT_BRKRG_USD + TAX_NON_REFUND_USD + PREM_TAX_USD
                     + COMM_USD + OVR_COMM_USD + SLDNG_SCL_COMM_USD
                     + OTHR_EXPNS_USD) AS TotalDeductionsUSD ,
        ( -1 ) * SUM(( TIRS_ACCT_BRKRG + TAX_NON_REFUND + PREM_TAX + COMM
                       + OVR_COMM + SLDNG_SCL_COMM + OTHR_EXPNS ) - DAC_ASST) AS TotalDeductionsOrigEarned ,
        ( -1 ) * SUM(( TIRS_ACCT_BRKRG_USD + TAX_NON_REFUND_USD + PREM_TAX_USD
                       + COMM_USD + OVR_COMM_USD + SLDNG_SCL_COMM_USD
                       + OTHR_EXPNS_USD ) - DAC_ASST_BLENDED_USD) AS TotalDeductionsUSDEarned ,
        ( -1 ) * SUM(DAC_ASST) AS TotalDeductionsOrigUnearned ,
        ( -1 ) * SUM(DAC_ASST_BLENDED_USD) AS TotalDeductionsUSDUnearned ,
        SUM(WRTN_PREM - ( TIRS_ACCT_BRKRG + TAX_NON_REFUND + PREM_TAX + COMM
                          + OVR_COMM + SLDNG_SCL_COMM + OTHR_EXPNS )) AS NetWrittenPremiumOrig ,
        SUM(WRTN_PREM_USD - ( TIRS_ACCT_BRKRG_USD + TAX_NON_REFUND_USD
                              + PREM_TAX_USD + COMM_USD + OVR_COMM_USD
                              + SLDNG_SCL_COMM_USD + OTHR_EXPNS_USD )) AS NetWrittenPremiumUSD ,
        SUM(( WRTN_PREM - UNERND_PREM ) - ( ( TIRS_ACCT_BRKRG + TAX_NON_REFUND
                                              + PREM_TAX + COMM + OVR_COMM
                                              + SLDNG_SCL_COMM + OTHR_EXPNS )
                                            - DAC_ASST )) AS NetWrittenPremiumOrigEarned ,
        SUM(( WRTN_PREM_USD - UNERND_PREM_BLENDED_USD )
            - ( ( TIRS_ACCT_BRKRG_USD + TAX_NON_REFUND_USD + PREM_TAX_USD
                  + COMM_USD + OVR_COMM_USD + SLDNG_SCL_COMM_USD
                  + OTHR_EXPNS_USD ) - DAC_ASST_BLENDED_USD )) AS NetWrittenPremiumUSDEarned ,
        SUM(UNERND_PREM - DAC_ASST) AS NetWrittenPremiumOrigUnearned ,
        SUM(UNERND_PREM_BLENDED_USD - DAC_ASST_BLENDED_USD) AS NetWrittenPremiumUSDUnearned ,
        MC.PLCY_SRC  COLLATE database_default AS PolicySource ,
        MC.RPT_OFF_NAME  COLLATE database_default AS Branch ,
        REPLACE(CONVERT(VARCHAR(20), MAP_REGT_DT.MONTH_CODE), 'M', '/') COLLATE database_default AS AccountingPeriod ,
        MAP_REGT_DT.K2PERIOD_OF_TIME AS AccountingDate ,
        CASE WHEN mc.PRO_RATA_XOL_CD = 'X' THEN 0
             ELSE 1
        END
FROM    EDW_PREPROD.dbo.MAP_CONTRACT MC --map contract
        JOIN EDW_PREPROD.dbo.ATT_CNTRCT_SEC ATT_CNTRCT_SEC --on contract section 
        ON ATT_CNTRCT_SEC.BE_ID = MC.CNTRCT_SEC
           AND ATT_CNTRCT_SEC.START_DATE <= GETDATE()
           AND ATT_CNTRCT_SEC.END_DATE > GETDATE()--get latest record
        JOIN EDW_PREPROD.lloyds.RS_RI_Acct_llyds FACT_ACCT ---accounting result set
        ON FACT_ACCT.CONTRACT_OID = MC.BE_ID
           AND MC.START_DATE <= GETDATE()
           AND MC.END_DATE > GETDATE()--get latest record
        JOIN EDW_PREPROD.dbo.MAP_TIME MAP_REGT_DT --map time
        ON MAP_REGT_DT.BE_ID = FACT_ACCT.TIRS_ACCT_RGTN_DAY__OID--registration oid
        JOIN EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR MAP_ORIGINAL_CURR_ACCTS --original currency
        ON MAP_ORIGINAL_CURR_ACCTS.BE_ID = FACT_ACCT.TIRS_ORIG_TIRS_ORIG_CURR_--on original currency
WHERE   1 = 1
        AND ( MC.CONTRACT_REFERENCE NOT IN ( 'P00567X11A' )
              OR MC.CONTRACT_REFERENCE IS NULL
            )----this is a void policy
        AND MC.PLCY_SRC != 'OPENBOX'
GROUP BY MC.DIV_NAME ,
        CASE WHEN MC.RPT_OFF_CD = '10' THEN 'ASIA'
             ELSE 'LNDN'
        END ,
        MC.DEPT_NAME ,
        CASE WHEN MC.PLCY_SRC = 'OPENBOX' THEN MC.CONTRACT_REFERENCE
             ELSE MC.CONTRACT_NBR
        END ,
		ATT_CNTRCT_SEC.section_reference ,
        MC.CNTRCT_STATUS_NAME ,
        MC.EFF_DT ,
        MC.ACTIVE_DT ,
        MC.EXP_DT ,
        MC.UNDERWRITING_YEAR ,
        COALESCE(FACT_ACCT.RISK_LOC_CNTRY, MC.EXPOS_TERR_NAME) ,
        MC.CEDNG_COMPANY_NAME ,
        MC.PLCY_SRC ,
        MC.RPT_OFF_NAME ,
        REPLACE(CONVERT(VARCHAR(20), MAP_REGT_DT.MONTH_CODE), 'M', '/') COLLATE database_default ,
        MAP_ORIGINAL_CURR_ACCTS.TIRS_ORIG_CURR_CD ,
        MAP_REGT_DT.K2PERIOD_OF_TIME,
		mc.PRO_RATA_XOL_CD
UNION ALL
SELECT  ProductGroup ,
		DistributionChannel ,
		BusinessType ,
		T2Code ,
		T9Code ,
		Department ,
		OriginalCurrencyCode ,
		PolicyNumber ,
		PolicySectionCode ,
		PolicySectionReference ,
		PolicyStatus , 
		InceptionEffectiveDate ,
		ActiveDate ,
		ExpirationDate ,
		YOA ,
		RiskLocationCountry ,
		AssuredCompany ,
		GrossWrittenPremiumOrig ,
		GrossWrittenPremiumUSD ,
		GrossWrittenPremiumOrigEarned ,
		GrossWrittenPremiumUSDEarned ,
		GrossWrittenPremiumOrigUnearned ,
		GrossWrittenPremiumUSDUnearned ,
		TotalDeductionsOrig ,
		TotalDeductionsUSD ,
		TotalDeductionsOrigEarned ,
		TotalDeductionsUSDEarned ,
		TotalDeductionsOrigUnearned ,
		TotalDeductionsUSDUnearned ,
		NetWrittenPremiumOrig ,
		NetWrittenPremiumUSD ,
		NetWrittenPremiumOrigEarned ,
		NetWrittenPremiumUSDEarned ,
		NetWrittenPremiumOrigUnearned ,
		NetWrittenPremiumUSDUnearned ,
		PolicySource ,
		Branch ,
		AccountingPeriod ,
		AccountingDate ,
		isProrata
FROM    Insight.edw.tbl_ep_gp_llyds		
WHERE	PolicySource = 'OPENBOX'
AND BusinessType = 'Assumed'


UNION ALL

SELECT ProductGroup ,
		DistributionChannel ,
		BusinessType ,
		T2Code ,
		T9Code ,
		Department ,
		OriginalCurrencyCode ,
		PolicyNumber ,
		PolicySectionCode ,
		PolicySectionReference ,
		PolicyStatus , 
		InceptionEffectiveDate ,
		ActiveDate ,
		ExpirationDate ,
		YOA ,
		RiskLocationCountry ,
		AssuredCompany ,
		GrossWrittenPremiumOrig ,
		GrossWrittenPremiumUSD ,
		GrossWrittenPremiumOrigEarned ,
		GrossWrittenPremiumUSDEarned ,
		GrossWrittenPremiumOrigUnearned ,
		GrossWrittenPremiumUSDUnearned ,
		TotalDeductionsOrig ,
		TotalDeductionsUSD ,
		TotalDeductionsOrigEarned ,
		TotalDeductionsUSDEarned ,
		TotalDeductionsOrigUnearned ,
		TotalDeductionsUSDUnearned ,
		NetWrittenPremiumOrig ,
		NetWrittenPremiumUSD ,
		NetWrittenPremiumOrigEarned ,
		NetWrittenPremiumUSDEarned ,
		NetWrittenPremiumOrigUnearned ,
		NetWrittenPremiumUSDUnearned ,
		PolicySource ,
		Branch ,
		AccountingPeriod ,
		AccountingDate ,
		isProrata
FROM SRC_LLOYDS_DB.SSIS.tbl_ep_gp_llyds_manual_adjustments


