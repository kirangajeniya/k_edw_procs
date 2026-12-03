-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Vendor_DRW_Load_Full_v6



CREATE PROCEDURE [dbo].[usp_Vendor_DRW_Load_Full_v6]
AS
/**********************************************************************************
**     Name:     usp_Vendor_DRW_Load_Full
**     Desc:    Inserts to the dbo Vendor table for all periods  
** ----------------------------------------------------------------------------------------
** Use this procedure to Insert New Darwin vendors to the Accounting Database dbo.Vendors table
** This query gets a list of vendors that donot exist in the SunGL Chart of Accounts and creates the
** Transactions needed to add them to the chart of accounts via a SSIS package and text files generated  
** ----------------------------------------------------------------------------------------  
**   Tables:
**	   EDW_Preprod.dbo.ATT_PAYEE              
**	   SRC_DRW_DB.dbo.V_EDW_CLAIM_PAYEE 
**     src_drw_db.dbo.V_EDW_CLAIM_GROSS_PAYMENTS 
**     DM_DataStandard.SunGL.LegalEntityMap                        
**     SRC_SUN_DB.dbo.SSRFACC 
**     SRC_SUN_DB.dbo.SSRFADD  
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010    CJ				      Initial Version
**	   04/21/2011	 Vikram Bade		  Cleaned up and added to Subversion
**	   05/24/2011	 Vikram Bade		  Applied the filter based on Payment Method
**										  Deleted Long Commented out Code to clean up the Procedure.
**										  Increased the length of Address 2 and 3 from 30 to 35 Chars
**	   10/27/2011	 Vikram Bade		  Updated the Payment_Methods Query to change column Name from Active to PullToSL
**	   12/08/2014	 Darshan Patel		  Uppercase for AddrLine 1,2 and 3.
**     04/20/2020    Pavan Modem				      update to new table ATT_PAYEE_EDW from ATT_PAYEE tables 
**     2020-10-28    Stuart Steedman      SD-167658Added @MaxTransDate and @Logical_DailyDate in line with Vender_v6 load
**     2022-04-28    Masha Shtaveman      Added Email Address, Also moved RSDC out of main join for performance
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
        = MAX(cast(SUBSTRING(cast(transactiondate AS VARCHAR(8)), 5, 2) + '/'
                   + SUBSTRING(cast(transactiondate AS VARCHAR(8)), 7, 2) + '/'
                   + SUBSTRING(cast(transactiondate AS VARCHAR(8)), 1, 4) AS SMALLDATETIME))
      FROM dbo.subledger_v6 s
      JOIN admin.AccountingTreatment_v6 at
        ON at.AccountingTreatmentID = s.AccountingTreatmentID
     WHERE at.Treatment   = 'Losses'
       AND at.SubjectArea = 'Claims';

	--	SELECT @MaxTransDate = '2022-04-25 00:00:00' --temp - to remove

	SELECT @Logical_DailyDate = GETDATE();


	--drop temp table if exists
	IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#temp_rsdc') AND Type = 'U') 
				BEGIN
					DROP TABLE #temp_rsdc
				END
	
	SELECT   CLM_SECT_OID  
	INTO #temp_rsdc 
	FROM     EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
         JOIN      EDW_PREPROD.dbo.MAP_TIME MT
        ON MT.BE_ID                          = RDC.POSTING_DAY__OID
		 WHERE          MT.K2PERIOD_OF_TIME <= @Logical_DailyDate
         AND      MT.K2PERIOD_OF_TIME      >  @MaxTransDate


    INSERT INTO [Accounting].[dbo].[Vendor_v6] ([Period],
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
    SELECT      DISTINCT Cast(DATEPART(year, dbo.GetLastDateMonth(cast(payments.PROCESSED_DATE AS DATETIME))) AS CHAR(04))
                         + '0' + REPLICATE('0', 2 - LEN(DATEPART(month, payments.PROCESSED_DATE)))
                         + Cast(DATEPART(month, payments.PROCESSED_DATE) AS CHAR(02)) AS 'Period',
                         UPPER(Cast('CL' + SUBSTRING(PAY.PAYEE_CD, 5, 8) AS CHAR(10))) AS 'AccountCode',
                         Cast(V.VENDOR_ID AS VARCHAR(10)) AS 'Vendor_ID',
                         REPLACE(
                             UPPER(
                                 CASE
                                      WHEN SUBSTRING(v.Name1, 1, 1) = '&' THEN
                                          cast(' &' + SUBSTRING(v.Name1, 2, 30) AS VARCHAR(30))
                                      WHEN CAST(v.Name1 AS VARCHAR(30)) = 'Uncoded' THEN ' '
                                      ELSE CAST(v.Name1 AS VARCHAR(30))END),
                             ',',
                             '') AS 'AddrLine1',
                         REPLACE(
                             UPPER(
                                 CASE
                                      WHEN SUBSTRING(v.Name2, 1, 1) = '&' THEN
                                          cast(' &' + SUBSTRING(v.Name2, 2, 34) AS VARCHAR(35))
                                      WHEN CAST(v.Name2 AS VARCHAR(35)) = 'Uncoded' THEN ' '
                                      WHEN CAST(v.Name2 AS VARCHAR(35)) IS NULL THEN ' '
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
                                      ELSE CAST(v.Name3 AS VARCHAR(35))END),
                             ',',
                             '') AS 'AddrLine3',
                         UPPER(
                             CASE
                                  WHEN SUBSTRING(v.ADDRESS1, 1, 1) = '&' THEN
                                      Cast(' &' + SUBSTRING(v.ADDRESS1, 2, 34) AS VARCHAR(35))
                                  WHEN CAST(v.ADDRESS1 AS VARCHAR(35)) = 'Uncoded' THEN ' '
                                  WHEN CAST(v.ADDRESS1 AS VARCHAR(35)) IS NULL THEN ' '
                                  ELSE CAST(v.ADDRESS1 AS VARCHAR(35))END) AS 'AddrLine4',
                         UPPER(
                             CASE
                                  WHEN SUBSTRING(v.ADDRESS2, 1, 1) = '&' THEN
                                      Cast(' &' + SUBSTRING(v.ADDRESS2, 2, 34) AS VARCHAR(35))
                                  WHEN CAST(v.ADDRESS2 AS VARCHAR(35)) = 'Uncoded' THEN ' '
                                  WHEN CAST(v.ADDRESS2 AS VARCHAR(35)) IS NULL THEN ' '
                                  ELSE CAST(v.ADDRESS2 AS VARCHAR(35))END) AS 'AddrLine5',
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
                              WHEN CAST(PAYEE_PHONE_NBR AS VARCHAR(255)) = 'Uncoded' THEN ' '
                              WHEN CAST(PAYEE_PHONE_NBR AS VARCHAR(255)) IS NULL THEN ' '
                              ELSE CAST(PAYEE_PHONE_NBR AS VARCHAR(255))END AS 'PhoneNumber',
                         CASE
                              WHEN CAST(PAYEE_FAX_NBR AS VARCHAR(255)) = 'Uncoded' THEN ' '
                              WHEN CAST(PAYEE_FAX_NBR AS VARCHAR(255)) IS NULL THEN ' '
                              ELSE CAST(PAYEE_FAX_NBR AS VARCHAR(255))END AS 'FaxNumber',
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
                         payments.Carrier AS 'SourceLegalEntity',
                         CAST('COA ' AS CHAR(03)) AS 'FileSuffix',
                         UPPER(PAY.PAYEE_CD) AS 'Payee_ID',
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
       ,CAST ( ISNULL(UPPER(L.contact_email), ' ') AS  [varchar](50))  AS Contact_email
      FROM      EDW_Preprod.dbo.ATT_PAYEE_EDW PAY
      JOIN      SRC_DRW_DB.dbo.V_EDW_CLAIM_PAYEE v
        ON REPLACE(PAY.PAYEE_CD, 'DRPY', '') = v.PAYEE_ID COLLATE DATABASE_DEFAULT
	  JOIN EDW_PREPROD. dbo.LOOKUP_DRAGON_CLAIM_VENDOR L ON REPLACE(L.PAYEE_CD , 'DRPY', '') = v.PAYEE_ID COLLATE DATABASE_DEFAULT
	  JOIN      src_drw_db.dbo.V_EDW_CLAIM_GROSS_PAYMENTS payments
        ON pay.payee_cd                      = payments.PAYEE_ID_EDW COLLATE DATABASE_DEFAULT
      JOIN      DM_DataStandard.SunGL.LegalEntityMap legal -- <= add this to map legal Legal Entity
        ON legal.EdwLegalEntityCode          = payments.Carrier COLLATE DATABASE_DEFAULT
      JOIN      EDW_PREPROD.dbo.MAP_CLM_EDW MCE
        ON MCE.CLM_MSTR_REF                  = payments.CLAIMNO COLLATE Latin1_General_CI_AI
      JOIN      EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
        ON MPD.BE_ID                         = MCE.MSTR_PLCY_PARENT
      JOIN      [Accounting].dbo.[MBU_LegalEntity_Map_V6] V4_LE
        --  on V4_LE.V4_Legal_Entity = 	legal.LegalEntityCode
        -- Cata data LE need to convert to DNA first
        ON V4_LE.V4_Legal_Entity             = CASE
                                                    WHEN legal.LegalEntityCode IN ( 'DPR', 'DCI', 'DCS' ) THEN 'DNA'
                                                    ELSE legal.LegalEntityCode END
      LEFT JOIN [DM_DataStandard].[SunGL].[CanadaProvinceMap] cm
        ON cm.EDWLocationCode                = UPPER(MPD.RISK_LOC_ST_CD)COLLATE Latin1_General_CI_AI --UPPER(CAST(v.STATE_CODE as varchar(20)))			
      -- 2020-10-28 SAS SD-167658 Added @MaxTransDate and @Logical_DailyDate in line with Vender_v6 load
      -- MAS 4/28/2022 Moved the join out for performance
	   JOIN  #temp_rsdc     RDC
        ON RDC.CLM_SECT_OID                  = MCE.BE_ID
	  --JOIN      EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
   --     ON RDC.CLM_SECT_OID                  = MCE.BE_ID
   --   JOIN      EDW_PREPROD.dbo.MAP_TIME MT
   --     ON MT.BE_ID                          = RDC.POSTING_DAY__OID
     WHERE
		-- MAS 4/28/2022 Moved the join out for performance
        -- 2020-10-28 SAS SD-167658 Added @MaxTransDate and @Logical_DailyDate in line with Vender_v6 load
       --         MT.K2PERIOD_OF_TIME <= @Logical_DailyDate
       --AND      MT.K2PERIOD_OF_TIME      > @MaxTransDate
             PAY.start_date           = (   SELECT MAX(start_date)
                                                 FROM EDW_Preprod.dbo.ATT_PAYEE_EDW x1
                                                WHERE Pay.BE_ID = x1.BE_ID)
       AND      PAY.end_date             = (   SELECT MAX(end_date)
                                                 FROM EDW_Preprod.dbo.ATT_PAYEE_EDW x2
                                                WHERE Pay.BE_ID = x2.BE_ID)
       AND      payments.PROCESSED_DATE  = (   SELECT MAX(PROCESSED_DATE)
                                                 FROM src_drw_db.dbo.V_EDW_CLAIM_GROSS_PAYMENTS x3
                                                WHERE x3.PAYEE_ID_EDW COLLATE DATABASE_DEFAULT = payments.PAYEE_ID_EDW COLLATE DATABASE_DEFAULT)
       AND      payments.PROCESSED_DATE  > '2009-06-30'
       --New Filter based on Payment Method Applied
       AND      payments.PaymentMethod IN (   SELECT Description
                                                FROM Accounting.[admin].[payment_methods]
                                               WHERE PullToSL = 1 )
       AND      payments.PaymentMethod NOT IN ( 'T&E Reimbursement' )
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
     ORDER BY Cast(DATEPART(year, dbo.GetLastDateMonth(cast(payments.PROCESSED_DATE AS DATETIME))) AS CHAR(04)) + '0'
              + REPLICATE('0', 2 - LEN(DATEPART(month, payments.PROCESSED_DATE)))
              + Cast(DATEPART(month, payments.PROCESSED_DATE) AS CHAR(02)),
              UPPER(Cast('CL' + SUBSTRING(PAY.PAYEE_CD, 5, 8) AS CHAR(10))),
              Cast(V.VENDOR_ID AS VARCHAR(10));

END Try
BEGIN Catch
    EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage
END Catch




