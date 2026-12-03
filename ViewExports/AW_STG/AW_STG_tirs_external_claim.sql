

CREATE VIEW [tirs].[external_claim]
AS
    (

     SELECT mcc.CONTRACT_NBR ,
            SUBSTRING(mcc.CONTRACT_NBR, 1, 5) AS TREATY_NUMBER ,
            clm.TIRS_CLM_TYP_NAME ,
            mcc.RPT_OFF_NAME ,
            mcc.CLMS_PROCSS_CLM_DEPT ,
            clmcurr.TIRS_ORIG_CURR_NAME ,
            clmcurr.TIRS_ORIG_CURR_CD ,
            clm.TIRS_LOB_NAME AS lob_name ,
            clm.US_EXCH_RATE ,
            MIN(clm.US_EXCH_RATE) AS MIN_US_EXCH_RATE ,
            SUM(rsc.CLAIM_TOTAL_PA_1) AS LOSS_PAID ,
            SUM(rsc.CLAIM_TOTAL_PAID) AS LOSS_PAID_USD ,
                    --SUM(rsc.CHNG_AC_R_1) AS CHNG_AC_RES_ORIG ,
                    --SUM(rsc.CHNG_AC_RES) AS CHNG_AC_RES ,
            SUM(rsc.CHNG_L_1) AS LAE ,
            SUM(rsc.CHNG_LAE) AS LAE_USD ,
            SUM(rsc.CHNG_R_1) AS OS_LOSS ,
            SUM(rsc.CHNG_RES) AS OS_LOSS_USD ,
            rd.K2PERIOD_OF_TIME AS reg_date ,
            SUM(rsc.CHG_TOTAL_INCURR_1) AS CHANGE_IN_TOTAL_INCURRED_ORIG ,
            SUM(rsc.CHANGE_IN_TOTAL_INCURRED) AS CHANGE_IN_TOTAL_INCURRED ,
            INCEPT_DT ,
            EXP_DT ,
            FINANCIAL_LOB ,
            DIV_NAME ,
            DEPT_NAME,
			MIN(curr2.TIRS_ORIG_CURR_CD) AS TIRS_SETT_CURR_CD
			--,
			--CASE WHEN ( CASE
   --                                                           WHEN mcc.CONTRACT_REFERENCE <> ''
   --                                                           THEN mcc.CONTRACT_REFERENCE
   --                                                           ELSE mcc.CONTRACT_NBR
   --                                                         END ) NOT LIKE 'P%'
   --                                                  THEN clm.TIRS_CLM_CD
   --                                                  ELSE clm.CRSS_REF_CLM_NBR
   --                                             END AS ClaimsReference
     FROM   EDW_PREPROD.dbo.MAP_CONTRACT mcc
            INNER JOIN EDW_PREPROD.dbo.ATT_CNTRCT_SEC mcsc ON mcsc.BE_ID = mcc.CNTRCT_SEC
            INNER JOIN EDW_PREPROD.WHSUSR.RS_RI_Claims rsc ON mcsc.BE_ID = rsc.CNTRCT_SEC_OID
            INNER JOIN EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR clmcurr ON clmcurr.BE_ID = rsc.TIRS_ORIG_CURR_OID
            INNER JOIN EDW_PREPROD.dbo.MAP_TIRS_CLM clm ON clm.BE_ID = rsc.CLM_TXN_OID
            INNER JOIN EDW_PREPROD.dbo.MAP_TIME rd ON rsc.TIRS_CLM_REGT_DT_DAY__OID = rd.BE_ID
            LEFT JOIN EDW_PREPROD.dbo.MAP_LEDGER MAP_LEDGER -- Get Fields Related to  MAP_LEDGER
            ON clm.RECON_KEY = MAP_LEDGER.RECON_CD
            LEFT JOIN EDW_PREPROD.WHSUSR.RS_RI_CASH FACT_CASH -- Define Reserve AND Payment(for reserve no cash records exist)
            ON FACT_CASH.RECON_OID = MAP_LEDGER.BE_ID
            LEFT JOIN EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR curr2 -- Get Currency settle
            ON FACT_CASH.TIRS_SETT_TIRS_ORIG_CURR_ = curr2.BE_ID
     WHERE  mcc.END_DATE = '12/31/9999'
            AND mcsc.END_DATE = '12/31/9999'
            AND clm.END_DATE = '12/31/9999'
            AND clm.TIRS_CLM_TYP_NAME NOT  IN ( 'Informational Only',
                                                'Sub Claim' )
            AND mcc.PLCY_SRC = 'TIRS'
            AND mcc.CLMS_PROCSS_CLM_DEPT = 'Y'
     GROUP BY mcc.CONTRACT_NBR ,
            clm.TIRS_CLM_TYP_NAME ,
            mcc.RPT_OFF_NAME ,
            clm.US_EXCH_RATE ,
            mcc.CLMS_PROCSS_CLM_DEPT ,
            clmcurr.TIRS_ORIG_CURR_NAME ,
            clmcurr.TIRS_ORIG_CURR_CD ,
            clm.TIRS_LOB_NAME ,
            rd.K2PERIOD_OF_TIME ,
            INCEPT_DT ,
            EXP_DT ,
            FINANCIAL_LOB ,
            DIV_NAME ,
            DEPT_NAME
			--,
			--CASE WHEN ( CASE
   --                                                           WHEN mcc.CONTRACT_REFERENCE <> ''
   --                                                           THEN mcc.CONTRACT_REFERENCE
   --                                                           ELSE mcc.CONTRACT_NBR
   --                                                         END ) NOT LIKE 'P%'
   --                                                  THEN clm.TIRS_CLM_CD
   --                                                  ELSE clm.CRSS_REF_CLM_NBR
   --                                             END 
					
	) 


