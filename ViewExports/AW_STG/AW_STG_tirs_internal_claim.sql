

CREATE VIEW [tirs].[internal_claim]
AS
    ( SELECT    mc.RPT_OFF_NAME ,
                mc.CONTRACT_NBR ,
                LEFT(mc.CONTRACT_NBR, 5) AS TREATY_NBR ,
                ACCT_TO_DT.K2PERIOD_OF_TIME AS acct_to_dt ,
                MAX(ACCT_TO_DT.K2PERIOD_OF_TIME_1) AS maxacctto ,
                mc.CLMS_PROCSS_CLM_DEPT ,
                REG_DT.K2PERIOD_OF_TIME AS reg_date ,
                doctype.TIRS_ACCT_DOC_TYP_NAME AS doc_type ,
                curr.TIRS_ORIG_CURR_NAME ,
                curr.TIRS_ORIG_CURR_CD ,
                rs.LOB_NAME ,
                MAX(mc.PRO_RATA_XOL_NAME) AS ProRata ,
                SUM(rs.UNERND_PREM) AS uepr ,
                SUM(rs.DAC_ASST) AS dac ,
                SUM(rs.OS_LOSS) AS os_loss ,
                SUM(rs.OS_LOSS_EXP) AS os_loss_exp ,
                SUM(rs.TIRS_LAE) AS LAE ,
                SUM(rs.TIRS_LAE_USD) AS LAE_USD ,
                SUM(rs.OS_LOSS_EXP_USD) AS OS_LOSS_EXP_USD ,
                mc.UNDERWRITING_YEAR ,
                mc.INCEPT_DT ,
                mc.EXP_DT ,
                mc.EFF_DT ,
                mc.DIV_NAME ,
                mc.DEPT_NAME ,
                mc.CEDNG_COMPANY_NAME ,
                mc.CONTRACT_NAME ,
                mc.CEDING_COUNTRY ,
                mc.EXPOS_TERR_NAME ,
                sif_oif_icp.ICPFlag ,
                sif_oif_icp.SIF_OIF ,
                mc.FINANCIAL_LOB ,
                ISNULL(t9.T9_CODE, 'N/A') AS T9_CODE ,
                ISNULL(uwcurr.ORIG_CURR_CD_UW, 'N/A') AS ORIG_CURR_CD_UW ,
                ISNULL(uwcurr.ORIG_CURR_name_UW, 'N/A') AS ORIG_CURR_NAME_UW ,
-- tq 21-may-2012
                SUM(rs.LOSS_PAID) AS LOSS_PAID ,
                SUM(rs.LOSS_PAID_USD) AS LOSS_PAID_USD ,
                SUM(rs.LOSS_EXP_PAID) AS LOSS_EXP_PAID ,
                SUM(rs.LOSS_EXP_PAID_USD) AS LOSS_EXP_PAID_USD ,
                SUM(rs.OS_LOSS_USD) AS os_loss_USD
           -- INTO    sandbox.nreilly.staging_claims--edw_preprod.dbo.LOOKUP_TIRS_RAS_BASE
      FROM      EDW_PREPROD.dbo.MAP_CONTRACT mc ,
                EDW_PREPROD.dbo.ATT_CNTRCT_SEC mcs ,
                EDW_PREPROD.dbo.MAP_TIME ACCT_TO_DT ,
                EDW_PREPROD.dbo.MAP_TIME REG_DT ,
                EDW_PREPROD.WHSUSR.RS_RI_Acct rs ,
                EDW_PREPROD.dbo.MAP_TIRS_ACCT_DOC_TYP doctype ,
                EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR curr ,
                ( SELECT    LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) COLLATE database_default AS ContractNumber ,
                            ISNULL(CONVERT(VARCHAR(10), icp_ceded_flg),
                                   'Uncoded') AS ICPFlag ,
                            ISNULL(CONVERT(VARCHAR(10), offshore_onshore_cd),
                                   'Uncoded') AS SIF_OIF
                  FROM      SRC_TIRS_DB.dbo.trty_master
                ) sif_oif_icp ,
                ( SELECT    *
                  FROM      EDW_PREPROD.dbo.LOOKUP_TIRS_T9_CODES
                ) t9 ,
                ( SELECT DISTINCT
                            mcu.CONTRACT_NBR ,
                            ocurr.TIRS_ORIG_CURR_NAME AS ORIG_CURR_NAME_UW ,
                            ocurr.TIRS_ORIG_CURR_CD AS ORIG_CURR_CD_UW
                  FROM      EDW_PREPROD.dbo.MAP_CONTRACT mcu ,
                            EDW_PREPROD.dbo.ATT_CNTRCT_SEC mcsu ,
                            EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR ocurr ,
                            EDW_PREPROD.WHSUSR.RS_RI_Underwriting rsu
                  WHERE     mcu.START_DATE <= GETDATE()
                            AND mcu.END_DATE > GETDATE()
                            AND mcsu.START_DATE <= GETDATE()
                            AND mcsu.END_DATE > GETDATE()
                            AND mcsu.BE_ID = mcu.CNTRCT_SEC
                            AND rsu.CNTRCT_SEC_OID = mcu.BE_ID
                            AND ocurr.BE_ID = rsu.TIRS_ORIG_TIRS_ORIG_CURR_
                ) uwcurr
      WHERE     mc.START_DATE <= GETDATE()
                AND mc.END_DATE > GETDATE()
                AND mcs.START_DATE <= GETDATE()
                AND mcs.END_DATE > GETDATE()
                AND mcs.BE_ID = mc.CNTRCT_SEC
                AND rs.CONTRACT_OID = mc.BE_ID
                AND curr.BE_ID = rs.TIRS_ORIG_TIRS_ORIG_CURR_
                AND rs.TIRS_ACCT_DOC_TYP_OID = doctype.BE_ID
                AND REG_DT.BE_ID = rs.TIRS_ACCT_RGTN_DAY__OID
                AND ACCT_TO_DT.BE_ID = rs.TIRS_ACCT_ACCT_TO_DAY__OI
                AND sif_oif_icp.ContractNumber = mc.CONTRACT_NBR
                AND t9.SUB_DEPT_CD = mc.SUB_DEPT_CD
                AND uwcurr.CONTRACT_NBR = mc.CONTRACT_NBR
                AND mc.PLCY_SRC = 'TIRS'
      GROUP BY  mc.CONTRACT_NBR ,
                ACCT_TO_DT.K2PERIOD_OF_TIME ,
                mc.CLMS_PROCSS_CLM_DEPT ,
                REG_DT.K2PERIOD_OF_TIME ,
                doctype.TIRS_ACCT_DOC_TYP_NAME ,
                curr.TIRS_ORIG_CURR_NAME ,
                mc.RPT_OFF_NAME ,
                curr.TIRS_ORIG_CURR_CD ,
                rs.LOB_NAME ,
                mc.UNDERWRITING_YEAR ,
                mc.INCEPT_DT ,
                mc.EXP_DT ,
                mc.EFF_DT ,
                mc.DIV_NAME ,
                mc.DEPT_NAME ,
                mc.CEDNG_COMPANY_NAME ,
                mc.CONTRACT_NAME ,
                mc.CEDING_COUNTRY ,
                mc.EXPOS_TERR_NAME ,
                sif_oif_icp.ICPFlag ,
                sif_oif_icp.SIF_OIF ,
                mc.FINANCIAL_LOB ,
                t9.T9_CODE ,
                ISNULL(uwcurr.ORIG_CURR_CD_UW, 'N/A') ,
                ISNULL(uwcurr.ORIG_CURR_name_UW, 'N/A')
    )

