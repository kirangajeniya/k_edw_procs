-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_Lookup_WEBSURE_Payment_Ledger


--EXEC dbo.usp_load_Lookup_WEBSURE_Payment_Ledger

CREATE PROCEDURE dbo.usp_load_Lookup_WEBSURE_Payment_Ledger
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_Lookup_WEBSURE_Payment_Ledger
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.Lookup_WEBSURE_Payment_Ledger.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		01148/2019	Robert Mc Gonigle  Initial version.
        **              2024-02-01      Brent Dej          SD-270955 Include new Scheme 692 (GM Commericial UKC)
        **
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

          --SELECT * FROM EDW_PREPROD.[dbo].[Lookup_WEBSURE_Payment_Ledger]

          TRUNCATE TABLE EDW_PREPROD.[dbo].[Lookup_WEBSURE_Payment_Ledger]

INSERT INTO EDW_PREPROD.[dbo].[Lookup_WEBSURE_Payment_Ledger]
           (Payee_Code_SRC
           ,[Payee_Code]
           ,[Payee]
           --,[PayeeLegalName]
	         --,[PayeeLegalName2]
           ,[Payment_Currency]
           ,[Policy_Number]
           ,[Claim_Number]
           ,[Carrier]
           ,[Branch]
           ,[Product_Department_Name]
           ,[Product_Department_Code]
           ,[Broker]
           ,[Account_Code]
           ,[Account_Name]
           ,[Insured]
           ,[Movement_Type]
           ,[Transaction_Date]
           ,[Payment_Type]
           ,[Audit_Number]
           ,[Payment_Amount]
           ,[Account_Number]
           ,[ABA_Number]
           ,[Swift_Code]
           --,[Further_Credit]
           ,[ADDRESS]
           ,[Authorized_By]
           ,[Authorized_On]
           ,[Entered_By]
           ,[Entered_On]
           ,[Their_Reference]
           --,[Account_Contact]
           ,[Contact_Phone]
           ,[Email_Notification]
           )
          SELECT CAST(ISNULL(qa_payee.AccountID, 'N/A') AS VARCHAR(30)) AS Payee_Code_SRC
          , CAST(ISNULL(mpe.PAYEE_CD, 'Not classified at this level') AS VARCHAR(30)) AS Payee_Code
          , CAST(qa_payee.AccountName AS VARCHAR(200)) AS Payee
          --,CAST('TBD' AS varchar(200)) AS PayeeLegalName
          --,CAST('TBD' AS varchar(200)) AS PayeeLegalName2
          , CAST(ct.SettlementCurrency AS VARCHAR(6)) AS Payment_Currency
          , CAST((LTRIM(RTRIM((CAST(ISNULL((NULLIF(pol.CertificateNumber, '')), '-9999') AS  VARCHAR(15)) + '/' + CAST(ISNULL(pol.PolicyCode, '-9999') AS  VARCHAR(10)))))) AS VARCHAR(50)) AS Policy_Number
          , CAST(ct.ClaimCode AS VARCHAR(50)) AS Claim_Number
          , CAST('AWAE' AS VARCHAR(20)) AS Carrier  -- hardcoded in EDW
          --, CAST('LONDON' AS VARCHAR(15)) AS Branch  -- hardcoded in EDW  - old
          , CASE WHEN ct.DepartmentCode IN ('MAN') THEN 'MANCHESTER'
		         WHEN ct.DepartmentCode IN ('DUB') THEN 'DUBLIN'
				 ELSE 'LONDON'
		    END AS Branch  -- proposed
          , CAST(DL3M.L3_Name AS VARCHAR(50)) AS Product_Department_Name  -- not in genius table
          , CAST(DL3M.L3 AS VARCHAR(15)) AS Product_Department_Code  -- not in genius table
          , CAST(ISNULL(qa_broker.AccountName, 'N/A') AS VARCHAR(200)) AS Broker
          , CAST(ISNULL(qa_broker.AccountID, 'N/A') AS VARCHAR(10)) AS AccountCode
          , CAST(ISNULL(qa_broker.AccountName, 'N/A') AS VARCHAR(50)) AS AccountName
          , CAST(ISNULL(qa_client.AccountName, 'N/A') AS VARCHAR(200)) AS Insured
          , CAST(ISNULL(sett.Name, 'N/A') AS VARCHAR(50)) AS Movement_Type
          , ct.SettlementDate AS Transaction_Date
          , CAST(ISNULL(payn.Name, 'N/A') AS VARCHAR(50)) AS Payment_Type
          , CAST(ct.TransRef AS VARCHAR(20)) AS AuditNumber
          , CAST(ct.AmountSCY AS DECIMAL(18,2)) AS Payment_Amount
          ,	CAST(ISNULL(qa_payee.BankAccNumber, 'N/A') AS VARCHAR(100)) AS Account_Number
          , CAST(ISNULL(qa_payee.BankIBAN, 'N/A') AS VARCHAR(100)) AS ABA_Number
          --, CAST(ISNULL(qa_payee.BankSwift, 'N/A') AS VARCHAR(100)) AS Swift_Code
          , CAST(ISNULL(qa_payee.SortCode, 'N/A') AS VARCHAR(100)) AS Swift_Code
          --, CAST('TBD' AS VARCHAR(200)) AS Further_Credit
          , CAST((ISNULL(qa_payee.Address1, '') + ', ' + ISNULL(qa_payee.Address2, '') + ', ' + ISNULL(qa_payee.Address3, '') + ', ' + ISNULL(qa_payee.Address4, '') + ', ' + ISNULL(qa_payee.PostCode, '')) AS VARCHAR(250)) AS ADDRESS
          , CAST(ISNULL(ch_auth.CLM_HNDLR_NAME, 'N/A') AS VARCHAR(50)) AS Authorized_By
          , ct.SettlementDate AS Authorized_On
          , CAST(ISNULL(ch_ent.CLM_HNDLR_NAME, 'N/A') AS VARCHAR(100)) AS Entered_By
          , ct.SettlementDate AS Entered_On
          , CAST((ISNULL(tcs.TheirRef, 'N/A ') + ISNULL(tcs.Notes, '')) AS VARCHAR(50)) AS Their_Reference
          --, CAST('TBD' AS VARCHAR(15)) AS Account_Contact
          , CAST(ISNULL(qa_payee.Telephone, 'N/A') AS VARCHAR(100)) AS Contact_Phone
          , CAST((CASE WHEN CHARINDEX('@', ISNULL(qa_payee.Email, 'N/A')) = 0 THEN 'N/A' ELSE qa_payee.Email END) AS VARCHAR(250)) AS Email_Notification
          --INTO Sandbox.dbo.Lookup_WEBSURE_Payment_Ledger
          FROM aw_stg.websure.qryEDW_ClaimTransactions ct
          LEFT JOIN aw_stg.websure.qryEDW_Policy pol
          ON ct.PolicyCode = pol.PolicyCode
          LEFT JOIN AW_STG.websure.tblAccount qa_client
          ON ct.ClientCode = qa_client.AccountID
          LEFT JOIN aw_stg.websure.qryEDW_NLTransactions nlt
          ON CAST(ct.TransRef AS VARCHAR(20)) = nlt.PaymentRef  -- need to join on something else?
          LEFT JOIN AW_STG.websure.tblAccount qa_payee
          ON nlt.AccountCode = qa_payee.AccountID
          LEFT JOIN AW_STG.websure.tblAccount qa_broker
          ON ct.AgentCode = qa_broker.AccountID
          LEFT JOIN EDW_Staging.Websure.ClaimHandler ch_auth
          ON ct.HandlerCode = ch_auth.CLM_HNDLR_CD
          LEFT JOIN EDW_Staging.Websure.ClaimHandler ch_ent
          ON ct.UserID = ch_ent.CLM_HNDLR_CD
          LEFT JOIN AW_STG.websure.qryEDW_PolicyInsuredItem i ON ct.PolicyCode = i.PolicyCode
          AND ct.InsuredID = i.InsuredID
          LEFT JOIN DM_DataStandard.websure.PolicyLOB LOB ON LOB.websureSectioncode = SUBSTRING(LEFT(i.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', i.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', i.PremiumID) - 1) END)
          LEFT JOIN DM_DataStandard.dbo.DirectL3Mapping DL3M
          ON LOB.ProductDepartmentCode COLLATE DATABASE_DEFAULT = DL3M.PROD_DEPT_CD
          LEFT JOIN AW_STG.websure.tblClaimSettlement tcs
          ON ct.ClaimCode = tcs.ClaimID
          AND ct.TransRef = tcs.TransRef
          LEFT JOIN aw_stg.websure.qryEDW_Lookup sett
          ON ct.SettlementType = sett.Code
          AND sett.ListID = 'CLMSETTYPE'
          LEFT JOIN aw_stg.websure.qryEDW_Lookup payn
          ON tcs.PayMethod = payn.Code
          AND payn.ListID = 'PayMClmSet'

          LEFT JOIN EDW_PREPROD.dbo.MAP_PAYEE_EDW mpe
          ON 

          CASE WHEN qa_payee.AccountID IS NULL THEN 'Not classified at this level'
                      WHEN qa_payee.AccountID = '' THEN 'Not classified at this level'
                      --WHEN AccountCode = 'AW' THEN '-9999'
                      WHEN LEN(qa_payee.AccountID) > 7 THEN LEFT(qa_payee.AccountID, 10)
                      ELSE 'WEB' + qa_payee.AccountID END

                    COLLATE DATABASE_DEFAULT = mpe.Payee_CD

          --'Not classified at this level' = mpe.Payee_CD
          AND mpe.END_DATE = '9999-12-31 00:00:00.000'
          WHERE 1 = 1
          --AND ct.PolicyCode = 206553
          --AND ct.ClaimCode = 1313473
          AND ct.TransRef != 0
          --AND nlt.OutstandingSCY != 0
          AND nlt.AccountCode NOT IN ('AW')
          AND nlt.AccountCode NOT LIKE ('UW%')
          AND nlt.OutstandingSCY != 0
          AND ct.SchemeCode IN (612, 672, 692)
          --AND CASE WHEN NULLIF(nlt.DepartmentCode, 'GUL') IS NULL AND SUBSTRING(nlt.AccountCode, 1, 2) = 'AW' THEN 'AWE' ELSE nlt.DepartmentCode END = 'AWE'

          --AND ct.Claim_Number < 1314933
          --ORDER BY ct.ClaimCode
          --BROKER, Movement_Type, Payment_Type, Audit_Number, Further_Credit, Their_Reference, Account_Contact, Email_Notification
          --AND mpe.PAYEE_AM_BEST_RATING IS NULL
                        
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

