-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_additional_tds_claims_fields_SG


CREATE PROCEDURE dbo.usp_load_additional_tds_claims_fields_SG
AS
    SET NOCOUNT ON;
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 

        SET ANSI_WARNINGS OFF;

		DECLARE @source_key TINYINT
		SELECT @source_key = source_key FROM insight.dbo.sources WHERE source_name = 'PREMIUM SINGAPORE'
        
		DELETE EDW_Staging.dbo.ADDITIONAL_TDS_CLAIMS_FIELDS WHERE source_key = @source_key 
       
        INSERT  INTO dbo.ADDITIONAL_TDS_CLAIMS_FIELDS  
------ GROSS PAYMENTS --------
                ( CLM_CD ,
                  SEC_CD ,
                  CLM_TRN_HDR_CD ,
                  PAYMENTTYPECODE ,
                  PAYMENTTYPEDESC ,
                  RECOVERFROMNAME ,
                  SUBROGATIONEXPIRYDATE ,
                  SUBROGATIONSTATUS ,
                  RECOVERAMOUNTRESERVE ,
                  RECOVERYAMOUNT ,
                  AMOUNTRECOVEREDORIGINAL ,
                  XOL_TO_BE_RECOVERED ,
				  Claimtypecode,
				  claimtypedesc,
				  source_key
                )
                SELECT  CLM_CD ,
                        SEC_CD ,
                        CLM_TRN_HDR_CD ,
                        PAYMENTTYPECODE ,
                        PAYMENTTYPEDESC ,
                        RECOVERFROMNAME ,
                        SUBROGATIONEXPIRYDATE ,
                        SUBROGATIONSTATUS ,
                        RECOVERAMOUNTRESERVE ,
                        RECOVERYAMOUNT ,
                        AMOUNTRECOVEREDORIGINAL ,
                        XOL_TO_BE_RECOVERED ,
						  Claimtypecode,
				          claimtypedesc,
						@source_key
                FROM    ( SELECT DISTINCT
                                    CASE WHEN CI.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-' + 'X' + '-' + 'X'
                                         WHEN CI.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-' + 'X'
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss2)))
                                    END AS CLM_CD ,
                                    CASE WHEN CI.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-' + 'X' + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                         WHEN CI.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss2)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                    END AS SEC_CD ,
                                    LTRIM(RTRIM(CL3.claim)) + '-' + 'P' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), CL3.clmant)))
                                    + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), CL3.clitem)))
                                    + '-' + LTRIM(RTRIM(CL3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(CL3.trnty1)) + '-'
                                    + LTRIM(RTRIM(CL3.branch)) + '-'
                                    + LTRIM(RTRIM(CL3.docno)) AS CLM_TRN_HDR_CD ,
                                    CL3.patycd AS PAYMENTTYPECODE ,
                                    SYM.itmdes AS PAYMENTTYPEDESC ,
                                    '-9999' AS RECOVERFROMNAME ,
                                    '1900-01-01' AS SUBROGATIONEXPIRYDATE ,
                                    '-9999' AS SUBROGATIONSTATUS ,
                                    0.00 AS RECOVERAMOUNTRESERVE ,
                                    0.00 AS RECOVERYAMOUNT ,
                                    0.00 AS AMOUNTRECOVEREDORIGINAL ,
                                    0.00 AS XOL_TO_BE_RECOVERED,
									cl3.cpc_cd AS Claimtypecode,
				                   xm.cpc_ld AS claimtypedesc
                          FROM      AW_SRC.premium_singapore.clm100 C
                                    JOIN AW_SRC.premium_singapore.Clm120 CI ON C.claim = CI.claim
                                    LEFT JOIN AW_SRC.premium_singapore.uwm130 RISK ON C.policy = RISK.policy
                                                              AND C.endcnt = RISK.endcnt
                                                              AND C.riskgp = RISK.riskgp
                                                              AND C.riskno = RISK.riskno
                                                              AND CI.itemno = RISK.itemno
                                    JOIN AW_SRC.premium_singapore.Clm130 CL3 ON CI.claim = CL3.claim
                                                              AND CI.clmant = CL3.clmant
                                                              AND CI.clitem = CL3.clitem
                                    LEFT JOIN AW_SRC.premium_singapore.sym100 SYM ON CL3.patycd = SYM.itmcod
									LEFT JOIN AW_SRC.premium_singapore.xmm070 xm ON cl3.cpc_cd = xm.cpc_cd AND c.class = xm.class
                          WHERE     C.branch = 'SB'
                                    AND tabcod = 'U078'
                          UNION 
---- REVERSAL RESERVES (GROSS)----
                          SELECT DISTINCT
                                    CASE WHEN CI.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-' + 'X' + '-' + 'X'
                                         WHEN CI.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-' + 'X'
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss2)))
                                    END AS CLM_CD ,
                                    CASE WHEN CI.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-' + 'X' + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                         WHEN CI.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss2)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                    END AS SEC_CD ,
                                    LTRIM(RTRIM(CL3.claim)) + '-' + 'R' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), CL3.clmant)))
                                    + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), CL3.clitem)))
                                    + '-' + LTRIM(RTRIM(CL3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(CL3.trnty1)) + '-'
                                    + LTRIM(RTRIM(CL3.branch)) + '-'
                                    + LTRIM(RTRIM(CL3.docno)) AS CLM_TRN_HDR_CD ,
                                    CL3.patycd AS PAYTYCD ,
                                    SYM.itmdes AS PAY_TYPE_DESC ,
                                    '-9999' AS RECOVERFROMNAME ,
                                    '1900-01-01' AS SUBROGATIONEXPIRYDATE ,
                                    '-9999' AS SUBROGATIONSTATUS ,
                                    0.00 AS RECOVERAMOUNTRESERVE ,
                                    0.00 AS RECOVERYAMOUNT ,
                                    0.00 AS AMOUNTRECOVEREDORIGINAL ,
                                    0.00 AS XOL_TO_BE_RECOVERED,
								   cl3.cpc_cd AS Claimtypecode,
				                   xm.cpc_ld AS claimtypedesc
                          FROM      AW_SRC.premium_singapore.clm100 C
                                    JOIN AW_SRC.premium_singapore.Clm120 CI ON C.claim = CI.claim
                                    LEFT JOIN AW_SRC.premium_singapore.uwm130 RISK ON C.policy = RISK.policy
                                                              AND C.endcnt = RISK.endcnt
                                                              AND C.riskgp = RISK.riskgp
                                                              AND C.riskno = RISK.riskno
                                                              AND CI.itemno = RISK.itemno
                                    JOIN AW_SRC.premium_singapore.Clm130 CL3 ON CI.claim = CL3.claim
                                                              AND CI.clmant = CL3.clmant
                                                              AND CI.clitem = CL3.clitem
                                    JOIN AW_SRC.premium_singapore.sym100 SYM ON CL3.patycd = SYM.itmcod
									LEFT JOIN AW_SRC.premium_singapore.xmm070 xm ON cl3.cpc_cd = xm.cpc_cd AND c.class = xm.class
                          WHERE     C.branch = 'SB'
                                    AND tabcod = 'U078'
                          UNION    
----------------------CEDED PAYMENTS---------------------
                          SELECT DISTINCT
                                    CASE WHEN CI.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-' + 'X' + '-' + 'X'
                                         WHEN CI.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-' + 'X'
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss2)))
                                    END AS CLM_CD ,
                                    CASE WHEN CI.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-' + 'X' + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                         WHEN CI.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss2)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                    END AS SEC_CD ,
                                    LTRIM(RTRIM(CL3.claim)) + '-' + 'P' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), CL3.clmant)))
                                    + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), CL3.clitem)))
                                    + '-' + LTRIM(RTRIM(CL3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(CL3.orgtrn)) + '-'
                                    + LTRIM(RTRIM(CL3.rico)) + '-'
                                    + LTRIM(RTRIM(CL3.csftq)) + '-'
                                    + LTRIM(RTRIM(CL3.currec)) + '-'
                                    + LTRIM(RTRIM(CL3.orgdoc)) AS CLM_TRN_HDR_CD ,
                                    'UNCODED' AS PAYMENTTYPECODE ,
                                    'UNCODED' AS PAYMENTTYPEDESC ,
                                    '-9999' AS RECOVERFROMNAME ,
                                    '1900-01-01' AS SUBROGATIONEXPIRYDATE ,
                                    '-9999' AS SUBROGATIONSTATUS ,
                                    0.00 AS RECOVERAMOUNTRESERVE ,
                                    0.00 AS RECOVERYAMOUNT ,
                                    0.00 AS AMOUNTRECOVEREDORIGINAL ,
                                    0.00 AS XOL_TO_BE_RECOVERED,
								   cl3.cpc_cd AS Claimtypecode,
				                   xm.cpc_ld AS claimtypedesc
                          FROM      AW_SRC.premium_singapore.clm100 C
                                    JOIN AW_SRC.premium_singapore.Clm120 CI ON C.claim = CI.claim
                                    LEFT JOIN AW_SRC.premium_singapore.uwm130 RISK ON C.policy = RISK.policy
                                                              AND C.endcnt = RISK.endcnt
                                                              AND C.riskgp = RISK.riskgp
                                                              AND C.riskno = RISK.riskno
                                                              AND CI.itemno = RISK.itemno
                                    --LEFT JOIN AW_SRC.PREMIUM_SINGAPORE.UWM200 RI1 ON C.POLICY = RI1.POLICY
                                    JOIN AW_SRC.premium_singapore.clm301 CL3 ON CI.claim = CL3.claim
                                                              AND CI.clmant = CL3.clmant
                                                              AND CI.clitem = CL3.clitem
                                    --JOIN AW_SRC.premium_singapore.sym100 SYM ON CL3.patycd = SYM.itmcod
									LEFT JOIN AW_SRC.premium_singapore.xmm070 xm ON cl3.cpc_cd = xm.cpc_cd AND c.class = xm.class
                          WHERE     C.branch = 'SB'
                          UNION 
--------------------------------------------------------------------------REVERSAL RESERVES(CEDED)---------------------------------------------------------------------------------------------
                          SELECT DISTINCT
                                    CASE WHEN CI.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-' + 'X' + '-' + 'X'
                                         WHEN CI.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-' + 'X'
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss2)))
                                    END AS CLM_CD ,
                                    CASE WHEN CI.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-' + 'X' + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                         WHEN CI.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss2)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                    END AS SEC_CD ,
                                    LTRIM(RTRIM(CL3.claim)) + '-' + 'R' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), CL3.clmant)))
                                    + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), CL3.clitem)))
                                    + '-' + LTRIM(RTRIM(CL3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(CL3.orgtrn)) + '-'
                                    + LTRIM(RTRIM(CL3.rico)) + '-'
                                    + LTRIM(RTRIM(CL3.csftq)) + '-'
                                    + LTRIM(RTRIM(CL3.currec)) + '-'
                                    + LTRIM(RTRIM(CL3.orgdoc)) AS CLM_TRN_HDR_CD ,
                                    'UNCODED' AS PAYMENTTYPECODE ,
                                    'UNCODED' AS PAYMENTTYPEDESC ,
                                    '-9999' AS RECOVERFROMNAME ,
                                    '1900-01-01' AS SUBROGATIONEXPIRYDATE ,
                                    '-9999' AS SUBROGATIONSTATUS ,
                                    0.00 AS RECOVERAMOUNTRESERVE ,
                                    0.00 AS RECOVERYAMOUNT ,
                                    0.00 AS AMOUNTRECOVEREDORIGINAL ,
                                    0.00 AS XOL_TO_BE_RECOVERED,
								   cl3.cpc_cd AS Claimtypecode,
				                   xm.cpc_ld AS claimtypedesc
                          FROM      AW_SRC.premium_singapore.clm100 C
                                    JOIN AW_SRC.premium_singapore.Clm120 CI ON C.claim = CI.claim
                                    LEFT JOIN AW_SRC.premium_singapore.uwm130 RISK ON C.policy = RISK.policy
                                                              AND C.endcnt = RISK.endcnt
                                                              AND C.riskgp = RISK.riskgp
                                                              AND C.riskno = RISK.riskno
                                                              AND CI.itemno = RISK.itemno
                                    --LEFT JOIN AW_SRC.PREMIUM_SINGAPORE.UWM200 RI1 ON C.POLICY = RI1.POLICY
                                    JOIN AW_SRC.premium_singapore.clm301 CL3 ON CI.claim = CL3.claim
                                                              AND CI.clmant = CL3.clmant
                                                              AND CI.clitem = CL3.clitem
	                                LEFT JOIN AW_SRC.premium_singapore.xmm070 xm ON cl3.cpc_cd = xm.cpc_cd AND c.class = xm.class
                          WHERE     C.branch = 'SB' 

-------------------------------------------------------------------------------------
---------------------------------------- GROSS RESERVES------------------------------
                          UNION
                          SELECT DISTINCT
                                    CASE WHEN CI.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-' + 'X' + '-' + 'X'
                                         WHEN CI.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-' + 'X'
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss2)))
                                    END AS CLM_CD ,
                                    CASE WHEN CI.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-' + 'X' + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                         WHEN CI.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss2)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                    END AS SEC_CD ,
                                    CASE WHEN CR.trndat IS NULL THEN '-9999'
                                         ELSE LTRIM(RTRIM(CR.claim)) + '-'
                                              + 'R' + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), CR.clmant)))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), CR.clitem)))
                                              + '-' + LTRIM(RTRIM(CR.cpc_cd))
                                              + '-' + LTRIM(RTRIM(C.branch))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(40), CR.trndat, 112)))
                                              + '-'
                                              + LTRIM(RTRIM(REPLACE(CR.reltim,
                                                              ':', ''))) + '-'
                                              + LTRIM(RTRIM(REPLACE(CR.enttim,
                                                              ':', '')))
                                    END AS CLM_TRN_HDR_CD ,
                                    'UNCODED' AS PAYMENTTYPECODE ,
                                    'UNCODED' AS PAYMENTTYPEDESC ,
                                    '-9999' AS RECOVERFROMNAME ,
                                    '1900-01-01' AS SUBROGATIONEXPIRYDATE ,
                                    '-9999' AS SUBROGATIONSTATUS ,
                                    0.00 AS RECOVERAMOUNTRESERVE ,
                                    0.00 AS RECOVERYAMOUNT ,
                                    0.00 AS AMOUNTRECOVEREDORIGINAL ,
                                    0.00 AS XOL_TO_BE_RECOVERED,
									cr.cpc_cd AS Claimtypecode,
				                   xm.cpc_ld AS claimtypedesc
                          FROM      AW_SRC.premium_singapore.clm100 C
                                    JOIN AW_SRC.premium_singapore.Clm120 CI ON C.claim = CI.claim
                                    LEFT JOIN AW_SRC.premium_singapore.uwm130 RISK ON C.policy = RISK.policy
                                                              AND C.endcnt = RISK.endcnt
                                                              AND C.riskgp = RISK.riskgp
                                                              AND C.riskno = RISK.riskno
                                                              AND CI.itemno = RISK.itemno
                                    JOIN AW_SRC.premium_singapore.claim_reserves CR ON CI.claim = CR.claim
                                                              AND CI.clmant = CR.clmant
                                                              AND CI.clitem = CR.clitem
                                    LEFT JOIN AW_SRC.premium_singapore.xmm070 xm ON cr.cpc_cd = xm.cpc_cd AND c.class = xm.class
                          WHERE     C.branch = 'SB'
                                    AND CR.trndat IS NOT NULL
                          UNION 
-----------------------------------------------------CEDED RESERVES---------------------------------------------------------------------------------
                          SELECT DISTINCT
                                    CASE WHEN CI.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-' + 'X' + '-' + 'X'
                                         WHEN CI.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-' + 'X'
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss2)))
                                    END AS CLM_CD ,
                                    CASE WHEN CI.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-' + 'X' + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                         WHEN CI.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss2)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                    END AS SEC_CD ,
                                    LTRIM(RTRIM(CR.claim)) + '-' + 'R' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), CR.clmant)))
                                    + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), CR.clitem)))
                                    + '-' + LTRIM(RTRIM(CR.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(C.branch)) + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(40), CR.trndat, 112)))
                                    + '-' + LTRIM(RTRIM(REPLACE(CR.reltim, ':',
                                                              ''))) + '-'
                                    + LTRIM(RTRIM(REPLACE(CR.enttim, ':', ''))) AS CLM_TRN_HDR_CD ,
                                    'UNCODED' AS PAYMENTTYPECODE ,
                                    'UNCODED' AS PAYMENTTYPEDESC ,
                                    '-9999' AS RECOVERFROMNAME ,
                                    '1900-01-01' AS SUBROGATIONEXPIRYDATE ,
                                    '-9999' AS SUBROGATIONSTATUS ,
                                    0.00 AS RECOVERAMOUNTRESERVE ,
                                    0.00 AS RECOVERYAMOUNT ,
                                    0.00 AS AMOUNTRECOVEREDORIGINAL ,
                                    0.00 AS XOL_TO_BE_RECOVERED,
									cr.cpc_cd AS Claimtypecode,
				                    xm.cpc_ld AS claimtypedesc
                          FROM      AW_SRC.premium_singapore.clm100 C
                                    JOIN AW_SRC.premium_singapore.Clm120 CI ON C.claim = CI.claim
                                    LEFT JOIN AW_SRC.premium_singapore.uwm130 RISK ON C.policy = RISK.policy
                                                              AND C.endcnt = RISK.endcnt
                                                              AND C.riskgp = RISK.riskgp
                                                              AND C.riskno = RISK.riskno
                                                              AND CI.itemno = RISK.itemno
                                    --LEFT JOIN AW_SRC.PREMIUM_SINGAPORE.UWM200 RI1 ON C.POLICY = RI1.POLICY
                                    JOIN AW_SRC.premium_singapore.claim_reserves CR ON CI.claim = CR.claim
                                                              AND CI.clmant = CR.clmant
                                                              AND CI.clitem = CR.clitem
                                    JOIN AW_SRC.premium_singapore.RI_res RS ON C.claim = RS.claim
									LEFT JOIN AW_SRC.premium_singapore.xmm070 xm ON cr.cpc_cd = xm.cpc_cd AND c.class = xm.class
                          WHERE     C.branch = 'SB'
                                    AND CR.trndat IS NOT NULL
                          UNION 
------------------------------------------------------------------XOL AMOUNTS------------------------------------------------
                          SELECT DISTINCT
                                    CASE WHEN CI.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-' + 'X' + '-' + 'X'
                                         WHEN CI.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-' + 'X'
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss2)))
                                    END AS CLM_CD ,
                                    CASE WHEN CI.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-' + 'X' + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                         WHEN CI.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss2)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                    END AS SEC_CD ,
                                    LTRIM(RTRIM(CL1.claim)) + '-' + 'X' + '-'
                                    + LTRIM(RTRIM(CL1.csftq)) + '-'
                                    + LTRIM(RTRIM(CL1.xolno)) + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(40), CL1.trndat, 112))) AS CLM_TRN_HDR_CD ,
                                    'UNCODED' AS PAYMENTTYPECODE ,
                                    'UNCODED' AS PAYMENTTYPEDESC ,
                                    '-9999' AS RECOVERFROMNAME ,
                                    '1900-01-01' AS SUBROGATIONEXPIRYDATE ,
                                    '-9999' AS SUBROGATIONSTATUS ,
                                    0.00 AS RECOVERAMOUNTRESERVE ,
                                    0.00 AS RECOVERYAMOUNT ,
                                    0.00 AS AMOUNTRECOVEREDORIGINAL ,
                                    CL1.xolto AS XOL_TO_BE_RECOVERED,
									'UNCODED' AS Claimtypecode,
				                    'UNCODED' AS claimtypedesc
                          FROM      AW_SRC.premium_singapore.clm100 C
                                    JOIN AW_SRC.premium_singapore.Clm120 CI ON C.claim = CI.claim
                                    LEFT JOIN AW_SRC.premium_singapore.uwm130 RISK ON C.policy = RISK.policy
                                                              AND C.endcnt = RISK.endcnt
                                                              AND C.riskgp = RISK.riskgp
                                                              AND C.riskno = RISK.riskno
                                                              AND CI.itemno = RISK.itemno
                                    --LEFT JOIN AW_SRC.PREMIUM_SINGAPORE.UWM200 RI1 ON C.POLICY = RI1.POLICY
                                    JOIN AW_SRC.premium_singapore.Clm101 CL1 ON C.claim = CL1.claim
                          WHERE     C.branch = 'SB'
                          UNION  
---------------------------------------------------SUBROGATION RECOVERY AMOUNTS----------------------------------------------
                          SELECT DISTINCT
                                    CASE WHEN CI.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-' + 'X' + '-' + 'X'
                                         WHEN CI.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-' + 'X'
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss2)))
                                    END AS CLM_CD ,
                                    CASE WHEN CI.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-' + 'X' + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                         WHEN CI.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(C.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.loss2)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(CI.clitem)))
                                    END AS SEC_CD ,
                                    LTRIM(RTRIM(CL4.claim)) + '-' + 'X' + '-'
                                    + 'X' + '-' + 'X' AS CLM_TRN_HDR_CD ,
                                    CL4.typrec AS PAYMENTTYPECODE ,
                                    SYM.itmdes AS PAYMENTTYPEDESC ,
                                    CL4.Name AS RECOVERFROMNAME ,
                                    CL4.Sub_exp AS SUBROGATIONEXPIRYDATE ,
                                    CL4.Sub_stat AS SUBROGATIONSTATUS ,
                                    CL4.recover_r AS RECOVERAMOUNTRESERVE ,
                                    CL4.Recover AS RECOVERYAMOUNT ,
                                    CL4.recamt AS AMOUNTRECOVEREDORIGINAL ,
                                    0.00 AS XOL_TO_BE_RECOVERED,
							        'UNCODED' AS Claimtypecode,
				                    'UNCODED' AS claimtypedesc
                          FROM      AW_SRC.premium_singapore.clm100 C
                                    JOIN AW_SRC.premium_singapore.Clm120 CI ON C.claim = CI.claim
                                    LEFT JOIN AW_SRC.premium_singapore.uwm130 RISK ON C.policy = RISK.policy
                                                              AND C.endcnt = RISK.endcnt
                                                              AND C.riskgp = RISK.riskgp
                                                              AND C.riskno = RISK.riskno
                                                              AND CI.itemno = RISK.itemno
                                   -- LEFT JOIN AW_SRC.PREMIUM_SINGAPORE.UWM200 RI1 ON C.POLICY = RI1.POLICY
                                    JOIN AW_SRC.premium_singapore.clm140 CL4 ON C.claim = CL4.claim
                                    JOIN AW_SRC.premium_singapore.sym100 SYM ON CL4.typrec = SYM.itmcod
                          WHERE     C.branch = 'SB'
                                    AND tabcod = 'U078'
                        ) AS A;			
		
									
        SET @vn_rows_processed = ROWCOUNT_BIG();
				
		/*Gather info for etl_controller*/
			
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	
