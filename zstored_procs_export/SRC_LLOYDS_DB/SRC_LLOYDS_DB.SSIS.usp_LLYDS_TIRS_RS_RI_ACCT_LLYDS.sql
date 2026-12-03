-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_TIRS_RS_RI_ACCT_LLYDS



CREATE PROCEDURE [SSIS].[usp_LLYDS_TIRS_RS_RI_ACCT_LLYDS]
AS
    BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_TIRS_RS_RI_ACCT
* Parameters: None
*			
*  
* Purpose:	Adds Lloyds specific columns to RS_RI_ACCT
*              
* 
*			
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by:
* 07/12/2012	Simon Assender	Changed link to MAP_CONTRACT from off_name to off_cd and included 15 for Miami Lloyds Coverholder
* 02/25/2015	Tom Quinn		Earnings fixes for Contract 162192013 and doc nbr 394764
*
*********************************************************************************************************/


        SET NOCOUNT ON

        DECLARE @vsPrintMessage NVARCHAR(2000)= '' ,
            @vsSQL AS NVARCHAR(MAX)

        BEGIN TRY

            SET @vsPrintMessage = 'Delete Lloyds records'

            TRUNCATE TABLE EDW_PREPROD.lloyds.RS_RI_ACCT_LLYDS

            INSERT  INTO EDW_PREPROD.lloyds.RS_RI_ACCT_LLYDS
                    ( CONTRACT_OID ,
                      CRTD_TIRS_ACCT_USR_OID ,
                      LST_MOD_TIRS_ACCT_USR_OID ,
                      PERM_TIRS_ACCT_USR_OID ,
                      TIRS_ACCT_DOC_TYP_OID ,
                      TIRS_ACCT_ACCT_FRM_DAY__O ,
                      MONTH_ ,
                      QUARTER ,
                      YEAR_ ,
                      TIRS_ACCT_ACCT_TO_DAY__OI ,
                      MONT_1 ,
                      QUART_1 ,
                      YEA_1 ,
                      TIRS_ACCT_CRTD_DAY__OID ,
                      TIRS_ACCT_DUE_DAY__OID ,
                      TIRS_ACCT_LAST_MOD_DAY__O ,
                      TIRS_ACCT_PMNT_DAY__OID ,
                      TIRS_ACCT_RCV_DAY__OID ,
                      TIRS_ACCT_RGTN_DAY__OID ,
                      TIRS_ORIG_TIRS_ORIG_CURR_ ,
                      TIRS_SETT_TIRS_ORIG_CURR_ ,
                      TRANSACTION_REFERENCE ,
                      TRANSACTION_DATE ,
                      DOCUMENT_NUMBER ,
                      INVOICE_NUMBER ,
                      BYLINE_KEY ,
                      ANUT_RESRV ,
                      ANUT_RESRV_USD ,
                      BEGIN_IBNR ,
                      BEGIN_IBNR_USD ,
                      CASH_LOSS_ADV_AMT ,
                      CASH_LOSS_ADV_AMT_USD ,
                      CASH_LOSS_REFUND ,
                      CASH_LOSS_REFUND_USD ,
                      COM_ACCT_LOSS_REFUND ,
                      COM_ACCT_LOSS_REFUND_USD ,
                      COM_TOT ,
                      COM_TOT_USD ,
                      DAC_ASST ,
                      DAC_ASST_USD ,
                      DEFRD_COMM ,
                      DEFRD_COMM_USD ,
                      DEFRD_RLSD ,
                      DEFRD_RLSD_USD ,
                      DEFRD_WTHLD ,
                      DEFRD_WTHLD_USD ,
                      EARNED_PREM ,
                      EARNED_PREM_USD ,
                      END_IBNR ,
                      END_IBNR_USD ,
                      EXCH_DIFF ,
                      EXCH_DIFF_USD ,
                      FND_HELD_LOSS ,
                      FND_HELD_LOSS_USD ,
                      FND_HELD_PREM ,
                      FND_HELD_PREM_USD ,
                      FND_RLSD_LOSS ,
                      FND_RLSD_LOSS_USD ,
                      FND_RLSD_PREM ,
                      FND_RLSD_PREM_USD ,
                      INTR_FND_GRSS ,
                      INTR_FND_GRSS_USD ,
                      INTR_FND_NET ,
                      INTR_FND_NET_USD ,
                      LOB_TOT ,
                      LOB_TOT_USD ,
                      LOSS_EXP_PAID ,
                      LOSS_EXP_PAID_USD ,
                      LOSS_PAID ,
                      LOSS_PAID_USD ,
                      LOSS_PORT_IN ,
                      LOSS_PORT_IN_USD ,
                      LOSS_PORT_OUT ,
                      LOSS_PORT_OUT_USD ,
                      MATH_RESRV ,
                      MATH_RESRV_USD ,
                      NET_BAL_AMT_ORIG ,
                      NET_BAL_AMT_USD ,
                      NO_CLM_RBT ,
                      NO_CLM_RBT_USD ,
                      OS_LOSS ,
                      OS_LOSS_USD ,
                      OS_LOSS_EXP ,
                      OS_LOSS_EXP_USD ,
                      OTHR_EXPNS ,
                      OTHR_EXPNS_USD ,
                      OVR_COMM ,
                      OVR_COMM_USD ,
                      PREM_PORT_IN ,
                      PREM_PORT_IN_USD ,
                      PREM_PORT_OUT ,
                      PREM_PORT_OUT_USD ,
                      PREM_TAX ,
                      PREM_TAX_USD ,
                      PROFIT_COMM_PAID ,
                      PROFIT_COMM_PAID_USD ,
                      PROV_COMM ,
                      PROV_COMM_USD ,
                      RPRT_IBNR ,
                      RPRT_IBNR_USD ,
                      STLMT_BAL ,
                      STLMT_BAL_USD ,
                      SLDNG_SCL_COMM ,
                      SLDNG_SCL_COMM_USD ,
                      TAX_NON_REFUND ,
                      TAX_NON_REFUND_USD ,
                      TAX_REFUND ,
                      TAX_REFUND_USD ,
                      TIRS_ACCT_BRKRG ,
                      TIRS_ACCT_BRKRG_USD ,
                      COMM ,
                      COMM_USD ,
                      TIRS_LAE ,
                      TIRS_LAE_USD ,
                      ULTMT_PREM ,
                      ULTMT_PREM_USD ,
                      UNERND_PREM ,
                      UNERND_PREM_USD ,
                      UNPD_AMT_ORIG ,
                      UNPD_AMT_USD ,
                      WRTN_PREM ,
                      WRTN_PREM_USD ,
                      ZRCH_CONTG_FND ,
                      ZRCH_CONTG_FND_USD ,
                      ZRCH_IBNR ,
                      ZRCH_IBNR_USD ,
                      SIGN_LN_PCT ,
                      ACTL_SGN_LN_PCT ,
                      ACTL_SGN_ORDER_PCT ,
                      NET_WRTN_PREM ,
                      NET_WRTN_PREM_USD ,
                      SECTION_STATUS ,
                      PREMIUM_TYPE ,
                      REV_CD ,
                      LOB_NAME ,
                      PremiumFlag ,
                      ProRataFlag ,
                      BYLINE_KEY_ORIGINAL ,
                      BLENDED_EXCH_RATE ,
                      RISK_LOC_CNTRY ,
                      EARNED_PREM_BLENDED_USD ,
                      UNERND_PREM_BLENDED_USD ,
                      DAC_ASST_BLENDED_USD ,
                      UEPR_ORIG_VIEW ,
                      DAC_ASST_ORIG_VIEW ,
                      ACCT_PERIOD ,
                      WRTN_PREM_BLENDED_USD ,
                      OTHR_EXPNS_BLENDED_USD ,
                      TAX_NON_REFUND_BLENDED_USD ,
                      TIRS_ACCT_BRKRG_BLENDED_USD ,
                      COMM_BLENDED_USD
                    )
                    SELECT  CONTRACT_OID ,
                            CRTD_TIRS_ACCT_USR_OID ,
                            LST_MOD_TIRS_ACCT_USR_OID ,
                            PERM_TIRS_ACCT_USR_OID ,
                            TIRS_ACCT_DOC_TYP_OID ,
                            TIRS_ACCT_ACCT_FRM_DAY__O ,
                            MONTH_ ,
                            QUARTER ,
                            YEAR_ ,
                            TIRS_ACCT_ACCT_TO_DAY__OI ,
                            MONT_1 ,
                            QUART_1 ,
                            YEA_1 ,
                            TIRS_ACCT_CRTD_DAY__OID ,
                            TIRS_ACCT_DUE_DAY__OID ,
                            TIRS_ACCT_LAST_MOD_DAY__O ,
                            TIRS_ACCT_PMNT_DAY__OID ,
                            TIRS_ACCT_RCV_DAY__OID ,
                            TIRS_ACCT_RGTN_DAY__OID ,
                            TIRS_ORIG_TIRS_ORIG_CURR_ ,
                            TIRS_SETT_TIRS_ORIG_CURR_ ,
                            TRANSACTION_REFERENCE ,
                            TRANSACTION_DATE ,
                            DOCUMENT_NUMBER ,
                            INVOICE_NUMBER ,
                            BYLINE_KEY ,
                            ANUT_RESRV ,
                            ANUT_RESRV_USD ,
                            BEGIN_IBNR ,
                            BEGIN_IBNR_USD ,
                            CASH_LOSS_ADV_AMT ,
                            CASH_LOSS_ADV_AMT_USD ,
                            CASH_LOSS_REFUND ,
                            CASH_LOSS_REFUND_USD ,
                            COM_ACCT_LOSS_REFUND ,
                            COM_ACCT_LOSS_REFUND_USD ,
                            COM_TOT ,
                            COM_TOT_USD ,
                            DAC_ASST ,
                            DAC_ASST_USD ,
                            DEFRD_COMM ,
                            DEFRD_COMM_USD ,
                            DEFRD_RLSD ,
                            DEFRD_RLSD_USD ,
                            DEFRD_WTHLD ,
                            DEFRD_WTHLD_USD ,
                            EARNED_PREM ,
                            EARNED_PREM_USD ,
                            END_IBNR ,
                            END_IBNR_USD ,
                            EXCH_DIFF ,
                            EXCH_DIFF_USD ,
                            FND_HELD_LOSS ,
                            FND_HELD_LOSS_USD ,
                            FND_HELD_PREM ,
                            FND_HELD_PREM_USD ,
                            FND_RLSD_LOSS ,
                            FND_RLSD_LOSS_USD ,
                            FND_RLSD_PREM ,
                            FND_RLSD_PREM_USD ,
                            INTR_FND_GRSS ,
                            INTR_FND_GRSS_USD ,
                            INTR_FND_NET ,
                            INTR_FND_NET_USD ,
                            LOB_TOT ,
                            LOB_TOT_USD ,
                            LOSS_EXP_PAID ,
                            LOSS_EXP_PAID_USD ,
                            LOSS_PAID ,
                            LOSS_PAID_USD ,
                            LOSS_PORT_IN ,
                            LOSS_PORT_IN_USD ,
                            LOSS_PORT_OUT ,
                            LOSS_PORT_OUT_USD ,
                            MATH_RESRV ,
                            MATH_RESRV_USD ,
                            NET_BAL_AMT_ORIG ,
                            NET_BAL_AMT_USD ,
                            NO_CLM_RBT ,
                            NO_CLM_RBT_USD ,
                            OS_LOSS ,
                            OS_LOSS_USD ,
                            OS_LOSS_EXP ,
                            OS_LOSS_EXP_USD ,
                            OTHR_EXPNS ,
                            OTHR_EXPNS_USD ,
                            OVR_COMM ,
                            OVR_COMM_USD ,
                            PREM_PORT_IN ,
                            PREM_PORT_IN_USD ,
                            PREM_PORT_OUT ,
                            PREM_PORT_OUT_USD ,
                            PREM_TAX ,
                            PREM_TAX_USD ,
                            PROFIT_COMM_PAID ,
                            PROFIT_COMM_PAID_USD ,
                            PROV_COMM ,
                            PROV_COMM_USD ,
                            RPRT_IBNR ,
                            RPRT_IBNR_USD ,
                            STLMT_BAL ,
                            STLMT_BAL_USD ,
                            SLDNG_SCL_COMM ,
                            SLDNG_SCL_COMM_USD ,
                            TAX_NON_REFUND ,
                            TAX_NON_REFUND_USD ,
                            TAX_REFUND ,
                            TAX_REFUND_USD ,
                            TIRS_ACCT_BRKRG ,
                            TIRS_ACCT_BRKRG_USD ,
                            COMM ,
                            COMM_USD ,
                            TIRS_LAE ,
                            TIRS_LAE_USD ,
                            ULTMT_PREM ,
                            ULTMT_PREM_USD ,
                            UNERND_PREM ,
                            UNERND_PREM_USD ,
                            UNPD_AMT_ORIG ,
                            UNPD_AMT_USD ,
                            WRTN_PREM ,
                            WRTN_PREM_USD ,
                            ZRCH_CONTG_FND ,
                            ZRCH_CONTG_FND_USD ,
                            ZRCH_IBNR ,
                            ZRCH_IBNR_USD ,
                            SIGN_LN_PCT ,
                            ACTL_SGN_LN_PCT ,
                            ACTL_SGN_ORDER_PCT ,
                            NET_WRTN_PREM ,
                            NET_WRTN_PREM_USD ,
                            RS.SECTION_STATUS ,
                            PREMIUM_TYPE ,
                            REV_CD ,
                            LOB_NAME ,
                            PremiumFlag ,
                            ProRataFlag ,
                            BYLINE_KEY_ORIGINAL ,
                            BLENDED_EXCH_RATE ,
                            RISK_LOC_CNTRY ,
                            EARNED_PREM_BLENDED_USD ,
                            UNERND_PREM_BLENDED_USD ,
                            DAC_ASST_BLENDED_USD ,
                            UEPR_ORIG_VIEW ,
                            DAC_ASST_ORIG_VIEW ,
                            ACCT_PERIOD ,
                            WRTN_PREM_BLENDED_USD ,
                            OTHR_EXPNS_BLENDED_USD ,
                            TAX_NON_REFUND_BLENDED_USD ,
                            TIRS_ACCT_BRKRG_BLENDED_USD ,
                            COMM_BLENDED_USD
                    FROM    EDW_PREPROD.WHSUSR.RS_RI_ACCT RS
                            JOIN EDW_PREPROD.dbo.MAP_CONTRACT CON ON CON.BE_ID = RS.CONTRACT_OID
                                                              AND CON.END_DATE > GETDATE()
                                                              AND CON."START_DATE" <= GETDATE()
                    WHERE   1 = 1
                            AND ( ( CON.PLCY_SRC = 'TIRS'
                                    AND CON.RPT_OFF_CD IN ( '10', '15', '16' )
                                  )
                                  OR ( CON.PLCY_SRC = 'OPENBOX' )
                                )

/**********************************
Get the blended exchange rate
FOR TIRS AND PRM
**********************************/

            UPDATE  EDW_PREPROD.lloyds.RS_RI_ACCT_LLYDS
            SET     BLENDED_EXCH_RATE = 0
---WHERE BLENDED_EXCH_RATE IS NULL









  
  
            UPDATE  RS
            SET     BLENDED_EXCH_RATE = ISNULL(( SELECT CASE SUM(RSINNER.WRTN_PREM)
                                                          WHEN 0 THEN 0
                                                          ELSE CAST(SUM(RSINNER.WRTN_PREM_USD) AS DECIMAL(20,
                                                              8))
                                                              / SUM(RSINNER.WRTN_PREM)
                                                        END
                                                 FROM   EDW_PREPROD.lloyds.RS_RI_ACCT_LLYDS RSINNER  
--JOIN EDW_PREPROD.dbo.MAP_TIME MAP_REGT_DT_INNER  
--ON MAP_REGT_DT_INNER.BE_ID = RSINNER.TIRS_ACCT_RGTN_DAY__OID  
                                                 WHERE  RS.CONTRACT_OID = RSINNER.CONTRACT_OID
                                                        AND RS.TIRS_ORIG_TIRS_ORIG_CURR_ = RSINNER.TIRS_ORIG_TIRS_ORIG_CURR_  
--AND   MAP_REGT_DT_INNER.MONTH_CODE <=MAP_REGT_DT.MONTH_CODE  
                                                        AND RSINNER.WRTN_PREM <> 0
                                                        AND RSINNER.WRTN_PREM_USD <> 0
                                               ), 0)
            FROM    EDW_PREPROD.lloyds.RS_RI_ACCT_LLYDS RS  
--JOIN EDW_PREPROD.dbo.MAP_TIME MAP_REGT_DT  
--ON MAP_REGT_DT.BE_ID = RS.TIRS_ACCT_RGTN_DAY__OID  
            WHERE   1 = 1
                    AND RS.WRTN_PREM <> 0
                    AND RS.WRTN_PREM_USD <> 0
                    AND BLENDED_EXCH_RATE = 0












            UPDATE  RS
            SET     BLENDED_EXCH_RATE = ISNULL(( SELECT TOP 1
                                                        RSINNER.BLENDED_EXCH_RATE
                                                 FROM   EDW_PREPROD.lloyds.RS_RI_ACCT_LLYDS RSINNER
                                                        JOIN EDW_PREPROD.dbo.MAP_TIME MAP_REGT_DT_INNER ON MAP_REGT_DT_INNER.BE_ID = RSINNER.TIRS_ACCT_RGTN_DAY__OID
                                                 WHERE  RS.CONTRACT_OID = RSINNER.CONTRACT_OID
                                                        AND RS.TIRS_ORIG_TIRS_ORIG_CURR_ = RSINNER.TIRS_ORIG_TIRS_ORIG_CURR_
                                                        AND MAP_REGT_DT_INNER.MONTH_CODE <= MAP_REGT_DT.MONTH_CODE
                                                        AND RSINNER.BLENDED_EXCH_RATE <> 0
                                                 ORDER BY MAP_REGT_DT_INNER.MONTH_CODE DESC
                                               ), 0)
            FROM    EDW_PREPROD.lloyds.RS_RI_ACCT_LLYDS RS
                    JOIN EDW_PREPROD.dbo.MAP_TIME MAP_REGT_DT ON MAP_REGT_DT.BE_ID = RS.TIRS_ACCT_RGTN_DAY__OID
            WHERE   1 = 1
                    AND ( RS.BLENDED_EXCH_RATE = 0
                          OR RS.BLENDED_EXCH_RATE IS NULL
                        )


/****************************
Get Accounted To Date records
****************************/

            UPDATE  EDW_PREPROD.lloyds.RS_RI_ACCT_LLYDS
            SET     UNERND_PREM_BLENDED_USD = BLENDED_EXCH_RATE * UNERND_PREM ,
                    DAC_ASST_BLENDED_USD = BLENDED_EXCH_RATE * DAC_ASST ,
                    WRTN_PREM_BLENDED_USD = WRTN_PREM * BLENDED_EXCH_RATE


            SELECT  CONTRACT_OID ,
                    TIRS_ACCT_ACCT_TO_DAY__OI ,
                    TIRS_ORIG_TIRS_ORIG_CURR_ ,
                    TIRS_ACCT_RGTN_DAY__OID ,
                    ROW_NUMBER() OVER ( PARTITION BY CONTRACT_OID,
                                        TIRS_ORIG_TIRS_ORIG_CURR_,
                                        TIRS_ACCT_ACCT_TO_DAY__OI ORDER BY MAP_REG_DT.K2PERIOD_OF_TIME ) AS RowNum ,
                    MAP_ACCT_TO_DT.K2PERIOD_OF_TIME AS ACCT_TO_DT ,
                    MAP_REG_DT.K2PERIOD_OF_TIME AS REG_DT ,
                    UNERND_PREM ,
                    UNERND_PREM_BLENDED_USD ,
                    CONVERT(DECIMAL(20, 2), 0) AS REVERSAL_UNERND_PREM ,
                    CONVERT(DECIMAL(20, 2), 0) AS REVERSAL_UNERND_PREM_BLENDED_USD ,
                    DAC_ASST ,
                    DAC_ASST_BLENDED_USD ,
                    CONVERT(DECIMAL(20, 2), 0) AS REVERSAL_DAC_ASST ,
                    CONVERT(DECIMAL(20, 2), 0) AS REVERSAL_DAC_ASST_BLENDED_USD ,
                    CONVERT(DATETIME, NULL) AS PREV_ACCT_TO_DT
            INTO    #TEMP
            FROM    ( SELECT    CONTRACT_OID ,
                                TIRS_ACCT_ACCT_TO_DAY__OI ,
                                TIRS_ORIG_TIRS_ORIG_CURR_ ,
                                TIRS_ACCT_RGTN_DAY__OID ,
                                SUM(UNERND_PREM) AS UNERND_PREM ,
                                SUM(UNERND_PREM_BLENDED_USD) AS UNERND_PREM_BLENDED_USD ,
                                SUM(DAC_ASST) AS DAC_ASST ,
                                SUM(DAC_ASST_BLENDED_USD) AS DAC_ASST_BLENDED_USD
                      FROM      EDW_PREPROD.lloyds.RS_RI_ACCT_LLYDS
                      WHERE     CONTRACT_OID IN (
                                SELECT  CONTRACT_OID--CONTRACT_NBR
                                FROM    ( SELECT --CON.CONTRACT_NBR,
		DISTINCT                                    CONTRACT_OID ,
                                                    RS.TIRS_ACCT_ACCT_TO_DAY__OI--,MAP_ACCT_TO_DT.K2PERIOD_OF_TIME
                                          FROM      EDW_PREPROD.lloyds.RS_RI_ACCT_LLYDS RS --JOIN EDW_PREPROD.dbo.MAP_TIME MAP_ACCT_TO_DT
		--ON MAP_ACCT_TO_DT.BE_ID = RS.TIRS_ACCT_ACCT_TO_DAY__OI
                                                    JOIN EDW_PREPROD.dbo.MAP_CONTRACT CON ON CON.BE_ID = RS.CONTRACT_OID
                                                              AND CON.END_DATE > GETDATE()
                                          WHERE     UNERND_PREM <> 0
                                                    AND CON.PLCY_SRC = 'TIRS'
                                                    AND CON.RPT_OFF_CD IN (
                                                    '10', '15', '16' )
                                        ) v
                                GROUP BY CONTRACT_OID --CONTRACT_NBR
                                HAVING  COUNT(CONTRACT_OID) > 1 )
                      GROUP BY  CONTRACT_OID ,
                                TIRS_ACCT_ACCT_TO_DAY__OI ,
                                TIRS_ORIG_TIRS_ORIG_CURR_ ,
                                TIRS_ACCT_RGTN_DAY__OID
                      HAVING    SUM(UNERND_PREM) <> 0
--ORDER BY 1,2,3,4
                    ) v
                    JOIN EDW_PREPROD.dbo.MAP_TIME MAP_ACCT_TO_DT ON v.TIRS_ACCT_ACCT_TO_DAY__OI = MAP_ACCT_TO_DT.BE_ID
                    JOIN EDW_PREPROD.dbo.MAP_TIME MAP_REG_DT ON v.TIRS_ACCT_RGTN_DAY__OID = MAP_REG_DT.BE_ID



/*********************
Get previous accounted to date
*********************/
            UPDATE  T
            SET     PREV_ACCT_TO_DT = ( SELECT  MAX(ACCT_TO_DT)
                                        FROM    #TEMP T1
                                        WHERE   T1.CONTRACT_OID = T.CONTRACT_OID
                                                AND T1.TIRS_ORIG_TIRS_ORIG_CURR_ = T.TIRS_ORIG_TIRS_ORIG_CURR_
                                                AND T1.ACCT_TO_DT < T.ACCT_TO_DT
                                      )
            FROM    #TEMP T









            UPDATE  T
            SET     REVERSAL_UNERND_PREM = ISNULL(( SELECT  ( -1 )
                                                            * SUM(UNERND_PREM)
                                                    FROM    #TEMP TINNER
                                                    WHERE   TINNER.CONTRACT_OID = T.CONTRACT_OID
                                                            AND TINNER.TIRS_ORIG_TIRS_ORIG_CURR_ = T.TIRS_ORIG_TIRS_ORIG_CURR_
                                                            AND TINNER.ACCT_TO_DT = T.PREV_ACCT_TO_DT
                                                  ), 0) ,
                    REVERSAL_UNERND_PREM_BLENDED_USD = ISNULL(( SELECT
                                                              ( -1 )
                                                              * SUM(UNERND_PREM_BLENDED_USD)
                                                              FROM
                                                              #TEMP TINNER
                                                              WHERE
                                                              TINNER.CONTRACT_OID = T.CONTRACT_OID
                                                              AND TINNER.TIRS_ORIG_TIRS_ORIG_CURR_ = T.TIRS_ORIG_TIRS_ORIG_CURR_
                                                              AND TINNER.ACCT_TO_DT = T.PREV_ACCT_TO_DT
                                                              ), 0) ,
                    REVERSAL_DAC_ASST = ISNULL(( SELECT ( -1 ) * SUM(DAC_ASST)
                                                 FROM   #TEMP TINNER
                                                 WHERE  TINNER.CONTRACT_OID = T.CONTRACT_OID
                                                        AND TINNER.TIRS_ORIG_TIRS_ORIG_CURR_ = T.TIRS_ORIG_TIRS_ORIG_CURR_
                                                        AND TINNER.ACCT_TO_DT = T.PREV_ACCT_TO_DT
                                               ), 0) ,
                    REVERSAL_DAC_ASST_BLENDED_USD = ISNULL(( SELECT
                                                              ( -1 )
                                                              * SUM(DAC_ASST_BLENDED_USD)
                                                             FROM
                                                              #TEMP TINNER
                                                             WHERE
                                                              TINNER.CONTRACT_OID = T.CONTRACT_OID
                                                              AND TINNER.TIRS_ORIG_TIRS_ORIG_CURR_ = T.TIRS_ORIG_TIRS_ORIG_CURR_
                                                              AND TINNER.ACCT_TO_DT = T.PREV_ACCT_TO_DT
                                                           ), 0)
            FROM    #TEMP T
            WHERE   T.ROWNUM = 1


/*****************************************************

INSERT records from #TEMP to RS_EDW_PREPROD.lloyds.RS_RI_ACCT_LLYDS
******************************************************/


            INSERT  INTO EDW_PREPROD.lloyds.RS_RI_ACCT_LLYDS
                    ( CONTRACT_OID ,
                      CRTD_TIRS_ACCT_USR_OID ,
                      LST_MOD_TIRS_ACCT_USR_OID ,
                      PERM_TIRS_ACCT_USR_OID ,
                      TIRS_ACCT_DOC_TYP_OID ,
                      TIRS_ACCT_ACCT_FRM_DAY__O ,
                      MONTH_ ,
                      QUARTER ,
                      YEAR_ ,
                      TIRS_ACCT_ACCT_TO_DAY__OI ,
                      MONT_1 ,
                      QUART_1 ,
                      YEA_1 ,
                      TIRS_ACCT_CRTD_DAY__OID ,
                      TIRS_ACCT_DUE_DAY__OID ,
                      TIRS_ACCT_LAST_MOD_DAY__O ,
                      TIRS_ACCT_PMNT_DAY__OID ,
                      TIRS_ACCT_RCV_DAY__OID ,
                      TIRS_ACCT_RGTN_DAY__OID ,
                      TIRS_ORIG_TIRS_ORIG_CURR_ ,
                      TIRS_SETT_TIRS_ORIG_CURR_ ,
                      TRANSACTION_REFERENCE ,
                      TRANSACTION_DATE ,
                      DOCUMENT_NUMBER ,
                      INVOICE_NUMBER ,
                      BYLINE_KEY ,
                      ANUT_RESRV ,
                      ANUT_RESRV_USD ,
                      BEGIN_IBNR ,
                      BEGIN_IBNR_USD ,
                      CASH_LOSS_ADV_AMT ,
                      CASH_LOSS_ADV_AMT_USD ,
                      CASH_LOSS_REFUND ,
                      CASH_LOSS_REFUND_USD ,
                      COM_ACCT_LOSS_REFUND ,
                      COM_ACCT_LOSS_REFUND_USD ,
                      COM_TOT ,
                      COM_TOT_USD ,
                      DAC_ASST ,
                      DAC_ASST_USD ,
                      DEFRD_COMM ,
                      DEFRD_COMM_USD ,
                      DEFRD_RLSD ,
                      DEFRD_RLSD_USD ,
                      DEFRD_WTHLD ,
                      DEFRD_WTHLD_USD ,
                      EARNED_PREM ,
                      EARNED_PREM_USD ,
                      END_IBNR ,
                      END_IBNR_USD ,
                      EXCH_DIFF ,
                      EXCH_DIFF_USD ,
                      FND_HELD_LOSS ,
                      FND_HELD_LOSS_USD ,
                      FND_HELD_PREM ,
                      FND_HELD_PREM_USD ,
                      FND_RLSD_LOSS ,
                      FND_RLSD_LOSS_USD ,
                      FND_RLSD_PREM ,
                      FND_RLSD_PREM_USD ,
                      INTR_FND_GRSS ,
                      INTR_FND_GRSS_USD ,
                      INTR_FND_NET ,
                      INTR_FND_NET_USD ,
                      LOB_TOT ,
                      LOB_TOT_USD ,
                      LOSS_EXP_PAID ,
                      LOSS_EXP_PAID_USD ,
                      LOSS_PAID ,
                      LOSS_PAID_USD ,
                      LOSS_PORT_IN ,
                      LOSS_PORT_IN_USD ,
                      LOSS_PORT_OUT ,
                      LOSS_PORT_OUT_USD ,
                      MATH_RESRV ,
                      MATH_RESRV_USD ,
                      NET_BAL_AMT_ORIG ,
                      NET_BAL_AMT_USD ,
                      NO_CLM_RBT ,
                      NO_CLM_RBT_USD ,
                      OS_LOSS ,
                      OS_LOSS_USD ,
                      OS_LOSS_EXP ,
                      OS_LOSS_EXP_USD ,
                      OTHR_EXPNS ,
                      OTHR_EXPNS_USD ,
                      OVR_COMM ,
                      OVR_COMM_USD ,
                      PREM_PORT_IN ,
                      PREM_PORT_IN_USD ,
                      PREM_PORT_OUT ,
                      PREM_PORT_OUT_USD ,
                      PREM_TAX ,
                      PREM_TAX_USD ,
                      PROFIT_COMM_PAID ,
                      PROFIT_COMM_PAID_USD ,
                      PROV_COMM ,
                      PROV_COMM_USD ,
                      RPRT_IBNR ,
                      RPRT_IBNR_USD ,
                      STLMT_BAL ,
                      STLMT_BAL_USD ,
                      SLDNG_SCL_COMM ,
                      SLDNG_SCL_COMM_USD ,
                      TAX_NON_REFUND ,
                      TAX_NON_REFUND_USD ,
                      TAX_REFUND ,
                      TAX_REFUND_USD ,
                      TIRS_ACCT_BRKRG ,
                      TIRS_ACCT_BRKRG_USD ,
                      COMM ,
                      COMM_USD ,
                      TIRS_LAE ,
                      TIRS_LAE_USD ,
                      ULTMT_PREM ,
                      ULTMT_PREM_USD ,
                      UNERND_PREM ,
                      UNERND_PREM_USD ,
                      UNPD_AMT_ORIG ,
                      UNPD_AMT_USD ,
                      WRTN_PREM ,
                      WRTN_PREM_USD ,
                      ZRCH_CONTG_FND ,
                      ZRCH_CONTG_FND_USD ,
                      ZRCH_IBNR ,
                      ZRCH_IBNR_USD ,
                      SIGN_LN_PCT ,
                      ACTL_SGN_LN_PCT ,
                      ACTL_SGN_ORDER_PCT ,
                      NET_WRTN_PREM ,
                      NET_WRTN_PREM_USD ,
                      SECTION_STATUS ,
                      PREMIUM_TYPE ,
                      REV_CD ,
                      LOB_NAME ,
                      PremiumFlag ,
                      ProRataFlag ,
                      BYLINE_KEY_ORIGINAL ,
                      BLENDED_EXCH_RATE ,
                      RISK_LOC_CNTRY ,
                      EARNED_PREM_BLENDED_USD ,
                      UNERND_PREM_BLENDED_USD ,
                      DAC_ASST_BLENDED_USD ,
                      UEPR_ORIG_VIEW ,
                      DAC_ASST_ORIG_VIEW ,
                      ACCT_PERIOD ,
                      WRTN_PREM_BLENDED_USD ,
                      OTHR_EXPNS_BLENDED_USD ,
                      TAX_NON_REFUND_BLENDED_USD ,
                      TIRS_ACCT_BRKRG_BLENDED_USD ,
                      COMM_BLENDED_USD
                    )
                    SELECT  CONTRACT_OID = CONTRACT_OID ,
                            CRTD_TIRS_ACCT_USR_OID = NULL ,
                            LST_MOD_TIRS_ACCT_USR_OID = NULL ,
                            PERM_TIRS_ACCT_USR_OID = NULL ,
                            TIRS_ACCT_DOC_TYP_OID = NULL ,
                            TIRS_ACCT_ACCT_FRM_DAY__O = NULL ,
                            MONTH_ = NULL ,
                            QUARTER = NULL ,
                            YEAR_ = NULL ,
                            TIRS_ACCT_ACCT_TO_DAY__OI = TIRS_ACCT_ACCT_TO_DAY__OI ,
                            MONT_1 = NULL ,
                            QUART_1 = NULL ,
                            YEA_1 = NULL ,
                            TIRS_ACCT_CRTD_DAY__OID = NULL ,
                            TIRS_ACCT_DUE_DAY__OID = NULL ,
                            TIRS_ACCT_LAST_MOD_DAY__O = NULL ,
                            TIRS_ACCT_PMNT_DAY__OID = NULL ,
                            TIRS_ACCT_RCV_DAY__OID = NULL ,
                            TIRS_ACCT_RGTN_DAY__OID = TIRS_ACCT_RGTN_DAY__OID ,
                            TIRS_ORIG_TIRS_ORIG_CURR_ = TIRS_ORIG_TIRS_ORIG_CURR_ ,
                            TIRS_SETT_TIRS_ORIG_CURR_ = NULL ,
                            TRANSACTION_REFERENCE = NULL ,
                            TRANSACTION_DATE = NULL ,
                            DOCUMENT_NUMBER = CONTRACT_OID ,
                            INVOICE_NUMBER = CONTRACT_OID ,
                            BYLINE_KEY = CONTRACT_OID ,
                            ANUT_RESRV = 0 ,
                            ANUT_RESRV_USD = 0 ,
                            BEGIN_IBNR = 0 ,
                            BEGIN_IBNR_USD = 0 ,
                            CASH_LOSS_ADV_AMT = 0 ,
                            CASH_LOSS_ADV_AMT_USD = 0 ,
                            CASH_LOSS_REFUND = 0 ,
                            CASH_LOSS_REFUND_USD = 0 ,
                            COM_ACCT_LOSS_REFUND = 0 ,
                            COM_ACCT_LOSS_REFUND_USD = 0 ,
                            COM_TOT = 0 ,
                            COM_TOT_USD = 0 ,
                            DAC_ASST = REVERSAL_DAC_ASST ,
                            DAC_ASST_USD = REVERSAL_DAC_ASST_BLENDED_USD ,
                            DEFRD_COMM = 0 ,
                            DEFRD_COMM_USD = 0 ,
                            DEFRD_RLSD = 0 ,
                            DEFRD_RLSD_USD = 0 ,
                            DEFRD_WTHLD = 0 ,
                            DEFRD_WTHLD_USD = 0 ,
                            EARNED_PREM = 0 ,
                            EARNED_PREM_USD = 0 ,
                            END_IBNR = 0 ,
                            END_IBNR_USD = 0 ,
                            EXCH_DIFF = 0 ,
                            EXCH_DIFF_USD = 0 ,
                            FND_HELD_LOSS = 0 ,
                            FND_HELD_LOSS_USD = 0 ,
                            FND_HELD_PREM = 0 ,
                            FND_HELD_PREM_USD = 0 ,
                            FND_RLSD_LOSS = 0 ,
                            FND_RLSD_LOSS_USD = 0 ,
                            FND_RLSD_PREM = 0 ,
                            FND_RLSD_PREM_USD = 0 ,
                            INTR_FND_GRSS = 0 ,
                            INTR_FND_GRSS_USD = 0 ,
                            INTR_FND_NET = 0 ,
                            INTR_FND_NET_USD = 0 ,
                            LOB_TOT = 0 ,
                            LOB_TOT_USD = 0 ,
                            LOSS_EXP_PAID = 0 ,
                            LOSS_EXP_PAID_USD = 0 ,
                            LOSS_PAID = 0 ,
                            LOSS_PAID_USD = 0 ,
                            LOSS_PORT_IN = 0 ,
                            LOSS_PORT_IN_USD = 0 ,
                            LOSS_PORT_OUT = 0 ,
                            LOSS_PORT_OUT_USD = 0 ,
                            MATH_RESRV = 0 ,
                            MATH_RESRV_USD = 0 ,
                            NET_BAL_AMT_ORIG = 0 ,
                            NET_BAL_AMT_USD = 0 ,
                            NO_CLM_RBT = 0 ,
                            NO_CLM_RBT_USD = 0 ,
                            OS_LOSS = 0 ,
                            OS_LOSS_USD = 0 ,
                            OS_LOSS_EXP = 0 ,
                            OS_LOSS_EXP_USD = 0 ,
                            OTHR_EXPNS = 0 ,
                            OTHR_EXPNS_USD = 0 ,
                            OVR_COMM = 0 ,
                            OVR_COMM_USD = 0 ,
                            PREM_PORT_IN = 0 ,
                            PREM_PORT_IN_USD = 0 ,
                            PREM_PORT_OUT = 0 ,
                            PREM_PORT_OUT_USD = 0 ,
                            PREM_TAX = 0 ,
                            PREM_TAX_USD = 0 ,
                            PROFIT_COMM_PAID = 0 ,
                            PROFIT_COMM_PAID_USD = 0 ,
                            PROV_COMM = 0 ,
                            PROV_COMM_USD = 0 ,
                            RPRT_IBNR = 0 ,
                            RPRT_IBNR_USD = 0 ,
                            STLMT_BAL = 0 ,
                            STLMT_BAL_USD = 0 ,
                            SLDNG_SCL_COMM = 0 ,
                            SLDNG_SCL_COMM_USD = 0 ,
                            TAX_NON_REFUND = 0 ,
                            TAX_NON_REFUND_USD = 0 ,
                            TAX_REFUND = 0 ,
                            TAX_REFUND_USD = 0 ,
                            TIRS_ACCT_BRKRG = 0 ,
                            TIRS_ACCT_BRKRG_USD = 0 ,
                            COMM = 0 ,
                            COMM_USD = 0 ,
                            TIRS_LAE = 0 ,
                            TIRS_LAE_USD = 0 ,
                            ULTMT_PREM = 0 ,
                            ULTMT_PREM_USD = 0 ,
                            UNERND_PREM = REVERSAL_UNERND_PREM ,
                            UNERND_PREM_USD = REVERSAL_UNERND_PREM_BLENDED_USD ,
                            UNPD_AMT_ORIG = 0 ,
                            UNPD_AMT_USD = 0 ,
                            WRTN_PREM = 0 ,
                            WRTN_PREM_USD = 0 ,
                            ZRCH_CONTG_FND = 0 ,
                            ZRCH_CONTG_FND_USD = 0 ,
                            ZRCH_IBNR = 0 ,
                            ZRCH_IBNR_USD = 0 ,
                            SIGN_LN_PCT = 0 ,
                            ACTL_SGN_LN_PCT = 0 ,
                            ACTL_SGN_ORDER_PCT = 0 ,
                            NET_WRTN_PREM = 0 ,
                            NET_WRTN_PREM_USD = 0 ,
                            SECTION_STATUS = NULL ,
                            PREMIUM_TYPE = NULL ,
                            REV_CD = NULL ,
                            LOB_NAME = NULL ,
                            PremiumFlag = 0 ,
                            ProRataFlag = NULL ,
                            BYLINE_KEY_ORIGINAL = CONTRACT_OID ,
                            BLENDED_EXCH_RATE = REVERSAL_UNERND_PREM_BLENDED_USD
                            / REVERSAL_UNERND_PREM ,
                            RISK_LOC_CNTRY = NULL ,
                            EARNED_PREM_BLENDED_USD = 0 ,
                            UNERND_PREM_BLENDED_USD = REVERSAL_UNERND_PREM_BLENDED_USD ,
                            DAC_ASST_BLENDED_USD = REVERSAL_DAC_ASST_BLENDED_USD ,
                            UEPR_ORIG_VIEW = 0 ,
                            DAC_ASST_ORIG_VIEW = 0 ,
                            ACCT_PERIOD = NULL ,
                            WRTN_PREM_BLENDED_USD = 0 ,
                            OTHR_EXPNS_BLENDED_USD = 0 ,
                            TAX_NON_REFUND_BLENDED_USD = 0 ,
                            TIRS_ACCT_BRKRG_BLENDED_USD = 0 ,
                            COMM_BLENDED_USD = 0
                    FROM    #TEMP
                    WHERE   1 = 1
                            AND ROWNUM = 1
                            AND ( REVERSAL_UNERND_PREM <> 0
                                  OR REVERSAL_DAC_ASST <> 0
                                )
			
			-- Earnings Fixes

            UPDATE  EDW_PREPROD.lloyds.RS_RI_Acct_llyds
            SET     UNERND_PREM = -10600.65 ,
                    UNERND_PREM_USD = -10600.65 ,
                    UNERND_PREM_BLENDED_USD = -10600.65 ,
                    DAC_ASST = -3413.41 ,
                    dac_asst_usd = -3413.41 ,
                    DAC_ASST_BLENDED_USD = -3413.41
            WHERE   DOCUMENT_NUMBER = '394764'



        END TRY

        BEGIN CATCH
            EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
        END CATCH

        SET NOCOUNT OFF

    END









