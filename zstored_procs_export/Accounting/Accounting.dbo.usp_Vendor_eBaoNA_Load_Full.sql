-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Vendor_eBaoNA_Load_Full




CREATE   PROCEDURE [dbo].[usp_Vendor_eBaoNA_Load_Full]
AS
/**********************************************************************************
**     Name:     usp_Vendor_eBaoNA_Load_Full
**     Desc:    Inserts to the dbo Vendor table for all periods  
** ----------------------------------------------------------------------------------------
** (Based on the usp_Vendor_DRW_Load_Full_v6 procedure) Use this procedure to Insert New eBao vendors to the Accounting Database dbo.Vendor_eBaoNA table
** This query gets a list of vendors that donot exist in the SunGL Chart of Accounts and creates the
** Transactions needed to add them to the chart of accounts via a SSIS package and text files generated  
** ----------------------------------------------------------------------------------------  
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     08/11/2025    Sonal Pathak	      Initial Version
**********************************************************************************/

BEGIN Try

    DECLARE @ErrorMessage  VARCHAR(2000),
            @ErrorSeverity INT,
            @ErrorState    INT

    SET @ErrorMessage = '  '
    SET @ErrorSeverity = 0
    SET @ErrorState = 0

    DECLARE @MaxTransDate DATETIME;
    DECLARE @Logical_DailyDate DATETIME;

    -----------------------------------------------------  Add Transactions  ------------------------------------------------

    SELECT @MaxTransDate
        = ISNULL(MAX(cast(SUBSTRING(cast(transactiondate AS VARCHAR(8)), 5, 2) + '/'
                   + SUBSTRING(cast(transactiondate AS VARCHAR(8)), 7, 2) + '/'
                   + SUBSTRING(cast(transactiondate AS VARCHAR(8)), 1, 4) AS SMALLDATETIME)),'2025-09-01')
      FROM dbo.subledger_v6 s
      JOIN admin.AccountingTreatment_v6 at
        ON at.AccountingTreatmentID = s.AccountingTreatmentID
     WHERE at.Treatment   = 'Losses'
       AND at.SubjectArea = 'Claims'
	   AND s.SourceSystem = 'eBao NA'
	   ;

	--	SELECT @MaxTransDate = '2022-04-25 00:00:00' --temp - to remove

	SELECT @Logical_DailyDate = GETDATE();


	--drop temp table if exists
	IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#temp_rsdc') AND Type = 'U') 
				BEGIN
					DROP TABLE #temp_rsdc
				END
	


;with cte_payments AS
(
	select CONCAT_WS('-',CAST(CLAIM.claim_no AS VARCHAR),CAST(SUBCLAIM.seq_no AS VARCHAR),CAST(SUBCLAIM.insured_id_two AS VARCHAR)) AS SEC_CD,
		LEFT(PAYMODE.pay_mode_code, 25) AS PAYMENTMETHOD,
		UPPER(CASE SETTLE_PAYEE.delivery_type WHEN '1' THEN 'Mail'
			WHEN '2' THEN 'Express Mail'
			WHEN '3' THEN 'Return to Examiner'
			WHEN '4' THEN 'Wire'
			WHEN '5' THEN 'Fedwire'
			WHEN '6' THEN 'ACH'
			WHEN '7' THEN 'SWIFT'
			WHEN '8' THEN 'Rush Wire'
			ELSE SETTLE_PAYEE.delivery_type 
		END) AS PAYMENTDELIVERYTYPE,
		SETTLE_PAYEE.routing_number as ROUTING_NUMBER,
		SETTLE_PAYEE.account_no as ACCOUNT_NUMBER,
		CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR(30))+'_'+FORMAT(SETTLE_PAYEE.region_source,'00','en-US')  AS PAYEE_CD,
		SETTLE_PAYEE.to_email,
		CONVERT(VARCHAR(40), COALESCE(SETTLE.approve_date, SETTLE.submit_date), 101) AS PROCESSED_DATE,
		SETTLE_PAYEE.payee_id AS VENDOR_ID,
		SUBSTRING(SETTLE_PAYEE.payee_name, 1, 30) AS Name1,
		SUBSTRING(SETTLE_PAYEE.payee_name, 31, 35) AS Name2,
		SUBSTRING(SETTLE_PAYEE.payee_name, 66, 35) AS Name3,
		NULLIF(SUBSTRING(SETTLE_PAYEE.payee_name, 101, 35), '') AS NameOverflow,
		addr.address_line_1 AS ADDRESS1,
		addr.address_line_2 AS ADDRESS2,
		ISNULL(addr.city, '') AS CITY,
		ISNULL(CASE WHEN LEN(addr.[state]) > 2 THEN st.Code COLLATE DATABASE_DEFAULT ELSE addr.[state] COLLATE DATABASE_DEFAULT END, '') AS STATE_CODE,
		ISNULL(addr.post_code, '') AS ZIP_CODE,
		SETTLE_PAYEE.mobile_number AS PAYEE_PHONE_NBR,
		CONVERT(VARCHAR(80), NULL) AS PAYEE_FAX_NBR,
		CONVERT(VARCHAR(80), NULL) AS TAX_ID,
		SETTLE_PAYEE.to_email AS contact_email,
		CONCAT_WS('-','SET',
					CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR),
					CAST(SUBCLAIM.object_id AS VARCHAR),
					CAST(CASE
							WHEN RESERVE_TYPE.CLAIM_TYPE_CODE IS NULL OR RESERVE_TYPE.EXPENSE_FLAG IS NULL
								THEN 'NULLVAL'
							WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SAL' AND RESERVE_TYPE.EXPENSE_FLAG = 'N'
								THEN 'SAL'
							WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SAL' AND RESERVE_TYPE.EXPENSE_FLAG = 'Y'
								THEN 'SALEXP'
							WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SUB' AND RESERVE_TYPE.EXPENSE_FLAG = 'N'
								THEN 'SUB'
							WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SUB' AND RESERVE_TYPE.EXPENSE_FLAG = 'Y'
								THEN 'SUBEXP'
							WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'LOS' AND RESERVE_TYPE.EXPENSE_FLAG = 'N'
								THEN 'IND'
							WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'LOS' AND RESERVE_TYPE.EXPENSE_FLAG = 'Y'
								THEN 'EXP'
							ELSE
								'NULLVAL'
							END AS VARCHAR),
					CAST(SETTLE_ITEM.settle_item_id AS VARCHAR),
					CAST(ITEM.item_id AS VARCHAR)
			) AS CLM_TRN_HDR_CD
	FROM AW_SRC.eBao_na.claim_t_clm_case AS CLAIM
	LEFT JOIN AW_SRC.eBao_na.claim_t_clm_object AS SUBCLAIM
		ON SUBCLAIM.case_id = CLAIM.case_id
		AND SUBCLAIM.region_source = CLAIM.region_source
	LEFT JOIN AW_SRC.eBao_na.claim_t_clm_item AS ITEM
		ON SUBCLAIM.object_id = ITEM.object_id
		AND SUBCLAIM.region_source = ITEM.region_source
	LEFT JOIN AW_SRC.eBao_na.claim_t_clm_settle AS SETTLE
		ON SETTLE.case_id = CLAIM.case_id
		AND SETTLE.region_source = CLAIM.region_source
	LEFT JOIN AW_SRC.eBao_na.claim_t_clm_settle_payee AS SETTLE_PAYEE
		ON SETTLE_PAYEE.settle_id = SETTLE.settle_id
		AND SETTLE_PAYEE.region_source = SETTLE.region_source
	LEFT JOIN AW_SRC.eBao_na.claim_t_clm_settle_item AS SETTLE_ITEM
		ON SETTLE_ITEM.settle_payee_id = SETTLE_PAYEE.settle_payee_id
		   AND ITEM.item_id = SETTLE_ITEM.item_id
		   AND ITEM.region_source = SETTLE_ITEM.region_source
	LEFT JOIN AW_SRC.eBao_na.claim_t_clm_reserve_type AS RESERVE_TYPE
		ON RESERVE_TYPE.reserve_type_code = SETTLE_ITEM.reserve_type
		AND RESERVE_TYPE.region_source = SETTLE_ITEM.region_source
	LEFT JOIN AW_SRC.eBao_na.claim_t_pub_pay_mode AS PAYMODE 
		ON PAYMODE.pay_mode_id = try_convert(numeric(10, 0), SETTLE_PAYEE.pay_mode)
		AND PAYMODE.region_source = SETTLE_PAYEE.region_source
	LEFT JOIN AW_SRC.eBao_na.address_t_pub_address AS addr
		ON SETTLE_PAYEE.pty_address_id = addr.address_id
		and SETTLE_PAYEE.region_source = addr.region_source
	LEFT JOIN DM_DataStandard.dbo.StateCode AS st
		ON st.[state] COLLATE DATABASE_DEFAULT = addr.[state] COLLATE DATABASE_DEFAULT
	WHERE SUBCLAIM.status_code IS NOT NULL
			AND UPPER(SUBCLAIM.status_code) NOT IN ( 'FNOL', 'REJECT','REJECTED' )
			AND SETTLE.settlement_no IS NOT NULL
),
cte_payments_with_method AS
(
	select SEC_CD,
		PAYMENTMETHOD,
		PAYMENTDELIVERYTYPE,
		ROUTING_NUMBER,
		ACCOUNT_NUMBER,
		PAYEE_CD,
		to_email,
		PROCESSED_DATE,
		VENDOR_ID,
		Name1,
		Name2,
		Name3,
		NameOverflow,
		ADDRESS1,
		ADDRESS2,
		CITY,
		STATE_CODE,
		ZIP_CODE,
		PAYEE_PHONE_NBR,
		PAYEE_FAX_NBR,
		TAX_ID,
		contact_email,
		CLM_TRN_HDR_CD,
	   CASE WHEN LEN(ISNULL(PAYMENTDELIVERYTYPE, '')) > 0 THEN PAYMENTDELIVERYTYPE
			ELSE CASE PAYMENTMETHOD WHEN 'AUTO_CLEARING_HOUSE' THEN 'ACH'
				WHEN 'REVERSE_COPY' THEN 'Reverse/Copy'
				WHEN 'T&E_REIMBURSEMENT' THEN 'T&E Reimbursement'
				ELSE PAYMENTMETHOD END END
	   AS PAYMENTMETHOD_SUBLEDGER
	FROM cte_payments
)
    INSERT INTO [Accounting].[dbo].[Vendor_eBaoNA] ([Period],
                                                [AccountCode],
                                                [Vendor_ID],
                                                [AddrLine1],
                                                [AddrLine2],
                                                [AddrLine3],
                                                [AddrLine4],
                                                [AddrLine5],
                                                [AddrLine6],
                                                [PhoneNumber],
                                                [FaxNumber],
                                                [AccountDescription],
                                                [TaxCode],
                                                [AnalysisCode0],
                                                [AnalysisCode1],
                                                [AnalysisCode2],
                                                [AnalysisCode3],
                                                [AnalysisCode4],
                                                [AnalysisCode5],
                                                [AnalysisCode6],
                                                [AnalysisCode7],
                                                [AnalysisCode8],
                                                [AnalysisCode9],
                                                [LegalEntity],
                                                [SourceLegalEntity],
                                                [FileSuffix],
                                                [Payee_ID],
                                                [ActivityInd],
                                                [VendorCreatedDate],
                                                [City],
                                                [State_Code],
                                                [Zip_Code],
                                                [MBU],
												Contact_Email)
    SELECT      DISTINCT Cast(DATEPART(year, dbo.GetLastDateMonth(cast(V.PROCESSED_DATE AS DATETIME))) AS CHAR(04))
                         + '0' + REPLICATE('0', 2 - LEN(DATEPART(month, V.PROCESSED_DATE)))
                         + Cast(DATEPART(month, V.PROCESSED_DATE) AS CHAR(02)) AS 'Period',
                         UPPER(Cast('CL' + SUBSTRING(PAY.PAYEE_CD, 5, 8) AS CHAR(10))) AS 'AccountCode',
                         Cast(RIGHT(V.VENDOR_ID, 10) AS VARCHAR(10)) AS 'Vendor_ID',
                         REPLACE(
                             UPPER(
                                 CASE
                                      WHEN SUBSTRING(v.Name1, 1, 1) = '&' THEN
                                          cast(' &' + SUBSTRING(v.Name1, 2, 30) AS VARCHAR(30))
                                      WHEN CAST(v.Name1 AS VARCHAR(30)) = 'Uncoded' THEN ' '
                                      ELSE CAST(v.Name1 AS VARCHAR(30))END),
                             ',',
                             '') AS 'AddrLine1'
							 ,
                         REPLACE(
                             UPPER(
                                 CASE
                                      WHEN SUBSTRING(v.Name2, 1, 1) = '&' THEN
                                          cast(' &' + SUBSTRING(v.Name2, 2, 34) AS VARCHAR(35))
                                      WHEN CAST(v.Name2 AS VARCHAR(35)) = 'Uncoded' THEN ' '
                                      WHEN CAST(v.Name2 AS VARCHAR(35)) IS NULL THEN ' '
                                      WHEN LEN(v.Name2) = 0  THEN ' '
                                      ELSE CAST(v.Name2 AS VARCHAR(35))END),
                             ',',
                             '') AS 'AddrLine2',
                         REPLACE(
                             UPPER(
                                 CASE
                                      WHEN SUBSTRING(v.Name3, 1, 1) = '&' THEN
                                          Cast(' &' + SUBSTRING(v.Name3, 2, 34) AS VARCHAR(35))
                                      WHEN CAST(v.Name3 AS VARCHAR(35)) = 'Uncoded' THEN ' '
                                      WHEN CAST(v.Name3 AS VARCHAR(35)) IS NULL THEN ' '
                                      WHEN LEN(v.Name3) = 0  THEN ' '
                                      ELSE CAST(v.Name3 AS VARCHAR(35))END),
                             ',',
                             '') AS 'AddrLine3',
                         UPPER(
                             CASE
                                  WHEN SUBSTRING(COALESCE(v.NameOverflow, v.ADDRESS1), 1, 1) = '&' THEN
                                      Cast(' &' + SUBSTRING(COALESCE(v.NameOverflow, v.ADDRESS1), 2, 34) AS VARCHAR(35))
                                  WHEN CAST(COALESCE(v.NameOverflow, v.ADDRESS1) AS VARCHAR(35)) = 'Uncoded' THEN ' '
                                  WHEN CAST(COALESCE(v.NameOverflow, v.ADDRESS1) AS VARCHAR(35)) IS NULL THEN ' '
                                  WHEN LEN(COALESCE(v.NameOverflow, v.ADDRESS1)) = 0  THEN ' '
                                  ELSE CAST(COALESCE(v.NameOverflow, v.ADDRESS1) AS VARCHAR(35))END) AS 'AddrLine4',
                         UPPER(
							CASE WHEN LEN(v.NameOverflow) > 0 THEN
								 CASE
									  WHEN CAST(ISNULL(v.ADDRESS1, '') + ' ' + ISNULL(v.ADDRESS2, '') AS VARCHAR(35)) = 'Uncoded' THEN ' '
									  WHEN CAST(ISNULL(v.ADDRESS1, '') + ' ' + ISNULL(v.ADDRESS2, '') AS VARCHAR(35)) IS NULL THEN ' '
									  WHEN LEN(ISNULL(v.ADDRESS1, '') + ' ' + ISNULL(v.ADDRESS2, '')) = 0  THEN ' '
									  ELSE CAST(ISNULL(v.ADDRESS1, '') + ' ' + ISNULL(v.ADDRESS2, '') AS VARCHAR(35))END
							ELSE

								 CASE
									  WHEN SUBSTRING(v.ADDRESS2, 1, 1) = '&' THEN
										  Cast(' &' + SUBSTRING(v.ADDRESS2, 2, 34) AS VARCHAR(35))
									  WHEN CAST(v.ADDRESS2 AS VARCHAR(35)) = 'Uncoded' THEN ' '
									  WHEN CAST(v.ADDRESS2 AS VARCHAR(35)) IS NULL THEN ' '
									  WHEN LEN(v.ADDRESS2) = 0  THEN ' '
									  ELSE CAST(v.ADDRESS2 AS VARCHAR(35))END
								 END)
									  
							AS 'AddrLine5',
                         UPPER(
                             CAST(v.CITY AS VARCHAR(22)) + ', ' + CAST(v.STATE_CODE AS VARCHAR(02)) + '  '
                             + CASE
                                    WHEN SUBSTRING(CAST(v.ZIP_CODE AS VARCHAR(09)), 6, 3) = '000' THEN
                                        SUBSTRING(v.Zip_Code, 1, 5) + '   '
                                    WHEN LEN(CAST(v.ZIP_CODE AS VARCHAR(09))) = 9 THEN
                                        SUBSTRING(CAST(v.ZIP_CODE AS VARCHAR(09)), 1, 5) + '-'
                                        + SUBSTRING(CAST(v.ZIP_CODE AS VARCHAR(09)), 6, 4)
                                    ELSE CAST(v.ZIP_CODE AS VARCHAR(09))END) AS 'AddrLine6',
                         CASE
                              WHEN CAST(V.PAYEE_PHONE_NBR AS VARCHAR(255)) = 'Uncoded' THEN ' '
                              WHEN CAST(V.PAYEE_PHONE_NBR AS VARCHAR(255)) IS NULL THEN ' '
                              WHEN LEN(v.PAYEE_PHONE_NBR) = 0  THEN ' '
                              ELSE CAST(V.PAYEE_PHONE_NBR AS VARCHAR(255))END AS 'PhoneNumber',
                         CASE
                              WHEN CAST(V.PAYEE_FAX_NBR AS VARCHAR(255)) = 'Uncoded' THEN ' '
                              WHEN CAST(V.PAYEE_FAX_NBR AS VARCHAR(255)) IS NULL THEN ' '
                              WHEN LEN(v.PAYEE_FAX_NBR) = 0  THEN ' '
                              ELSE CAST(V.PAYEE_FAX_NBR AS VARCHAR(255))END AS 'FaxNumber',
                         UPPER(CAST(v.Address1 AS VARCHAR(255))) AS 'AccountDescription',
                         UPPER(CASE
                                    WHEN CAST(V.TAX_ID AS CHAR(20)) = 'Uncoded' THEN ' '
                                    WHEN CAST(V.TAX_ID AS CHAR(20)) IS NULL THEN ' '
                                    ELSE CAST(V.TAX_ID AS CHAR(20))END) AS 'TaxCode',
                         CAST('6600' AS CHAR(15)) AS 'AnalysisCode0',
                         CAST(' ' AS CHAR(15)) AS 'AnalysisCode1',
                         CAST(' ' AS CHAR(15)) AS 'AnalysisCode2',
                         CAST(' ' AS CHAR(15)) AS 'AnalysisCode3',
                         CAST(' ' AS CHAR(15)) AS 'AnalysisCode4',
                         CAST(' ' AS CHAR(15)) AS 'AnalysisCode5',
                         CAST(' ' AS CHAR(15)) AS 'AnalysisCode6',
                         CAST(' ' AS CHAR(15)) AS 'AnalysisCode7',
                         CAST(' ' AS CHAR(15)) AS 'AnalysisCode8',
                         CAST('Y              ' AS CHAR(15)) AS 'AnalysisCode9',
                         legal.LegalEntityCode AS 'LegalEntity',
                         RDC.TRANSACTION_INS_CD AS 'SourceLegalEntity',
                         CAST('COA ' AS CHAR(03)) AS 'FileSuffix',
                         RIGHT(UPPER(PAY.PAYEE_CD), 10) AS 'Payee_ID',
                         'A' AS 'ActivityInd',
                         PAY.START_DATE AS 'VendorCreatedDate',
                         UPPER(CAST(v.CITY AS VARCHAR(22))) AS City,
                         UPPER(CAST(v.STATE_CODE AS VARCHAR(20))) AS State_code,
                         UPPER(
                             CASE
                                  WHEN SUBSTRING(CAST(v.ZIP_CODE AS VARCHAR(09)), 6, 3) = '000' THEN
                                      SUBSTRING(v.Zip_Code, 1, 5) + '   '
                                  WHEN LEN(CAST(v.ZIP_CODE AS VARCHAR(09))) = 9 THEN
                                      SUBSTRING(CAST(v.ZIP_CODE AS VARCHAR(09)), 1, 5) + '-'
                                      + SUBSTRING(CAST(v.ZIP_CODE AS VARCHAR(09)), 6, 4)
                                  ELSE CAST(v.ZIP_CODE AS VARCHAR(09))END) AS Zip_code,
                         CASE
                              WHEN V4_LE.V4_LEGAL_ENTITY = 'DNA'
                               AND cm.Province_CD IS NOT NULL THEN 'UDN'
                              ELSE V4_LE.MBU_CODE END AS MBU_CODE
       ,CAST ( ISNULL(UPPER(V.contact_email), ' ') AS  [varchar](50))  AS Contact_email
			From
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			Inner Join		
				EDW_PREPROD.dbo.MAP_CLM_EDW MCE
			on		
				MPD.BE_ID = MCE.MSTR_PLCY_PARENT
			Left Outer Join 
				EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
			on		
				RDC.CLM_SECT_OID = MCE.BE_ID		

			INNER JOIN EDW_Preprod.dbo.ATT_PAYEE_EDW PAY
			ON pay.be_id = RDC.PAYEE_OID COLLATE DATABASE_DEFAULT
			INNER JOIN cte_payments_with_method as V
			ON pay.PAYEE_CD  = V.PAYEE_CD Collate Latin1_General_CI_AI
				AND RDC.TRANSACTION_REFERENCE = V.CLM_TRN_HDR_CD
			Inner Join Accounting.admin.payment_methods PM
--			LEFT Outer Join Accounting.admin.payment_methods PM
						   ON PM.description = V.PAYMENTMETHOD_SUBLEDGER  Collate Database_Default
			Inner Join		
				EDW_PREPROD.dbo.MAP_TIME MT		
			ON		
				MT.BE_ID = RDC.POSTING_DAY__OID
			JOIN      DM_DataStandard.SunGL.LegalEntityMap legal -- <= add this to map legal Legal Entity
				ON legal.EdwLegalEntityCode          = RDC.TRANSACTION_INS_CD COLLATE DATABASE_DEFAULT
		    JOIN      [Accounting].dbo.[MBU_LegalEntity_Map_V6] V4_LE
			    ON V4_LE.V4_Legal_Entity             = CASE
														WHEN legal.LegalEntityCode IN ( 'DPR', 'DCI', 'DCS' ) THEN 'DNA'
														ELSE legal.LegalEntityCode END
		    LEFT JOIN [DM_DataStandard].[SunGL].[CanadaProvinceMap] cm
			 ON cm.EDWLocationCode                = UPPER(MPD.RISK_LOC_ST_CD)COLLATE Latin1_General_CI_AI --UPPER(CAST(v.STATE_CODE as varchar(20)))			
			WHERE
					K2PERIOD_OF_TIME  <= @Logical_DailyDate
				and 
					K2PERIOD_OF_TIME  > @MaxTransDate
				And 
					MCE.CLAIM_SOURCE = 'eBao NA'
				And 
					MCE.CLM_MSTR_REF <> '-9999'
				And 
					MCE.CLM_SECT <> '$NOOID'
       --New Filter based on Payment Method Applied
       AND      V.PAYMENTMETHOD_SUBLEDGER IN (   SELECT Description
                                                FROM Accounting.[admin].[payment_methods]
                                               WHERE PullToSL = 1 )
       AND      V.PAYMENTMETHOD_SUBLEDGER NOT IN ( 'T&E Reimbursement' )
       AND      UPPER(
                    CASE
                         WHEN V4_LE.V4_LEGAL_ENTITY = 'DNA'
                          AND cm.Province_CD IS NOT NULL THEN 'UDN'
                         ELSE V4_LE.MBU_CODE END COLLATE database_default
                    + Cast('CL' + SUBSTRING(PAY.PAYEE_CD, 5, 8) AS CHAR(10)))NOT IN -- vendor is not already in the SUN chart of accounts 
                --(SELECT [ACCNT_CODE]  COLLATE database_default       -- This is iVos PAYEE_CD 
                --	FROM SRC_SUN_DB.dbo.SSRFACC  -- Sun Chart of Accounts
                --  WHERE ACCNT_TYPE COLLATE SQL_Latin1_General_CP1_CI_AS = 'C' )
                (   SELECT MBU + ACNT_CODE
                      FROM accounting.dbo.v_existing_vender_acnt
                     WHERE ACNT_TYPE = 1 )

END Try
BEGIN Catch
    EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage
END Catch





