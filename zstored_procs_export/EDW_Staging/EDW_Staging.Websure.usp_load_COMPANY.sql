-- Database: EDW_Staging
-- Schema: Websure
-- Procedure: usp_load_COMPANY


--EXEC Websure.usp_load_COMPANY
--SELECT * FROM EDW_Staging.Websure.COMPANY WHERE AssuredFlag = 'Y' order by 1

CREATE PROCEDURE Websure.usp_load_COMPANY
AS 

/*******************************************************************************************************************************
**		Date:		Author:			Description:
**		----------	------------	---------------------------------------
**		??			???				Initial Version
**		2021-05-12	Colin Daley		SD-152791: Changing Payee flag definition to use Payee input during claim settlement process
*******************************************************************************************************************************/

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

		TRUNCATE TABLE EDW_Staging.Websure.Company;

		--insert all party ids from SG--
		INSERT  INTO EDW_Staging.Websure.Company 
				(
				CompanyCode ,
                CompanyName ,
                LegalName ,
                AddressName ,
                Address ,
                AddressLine1 ,
                AddressLine2 ,
                AddressLine3 ,
                AddressLine4 ,
                AddressLine5 ,
                DomicileRegion ,
                DomicileRegionName ,
                DomicileCountry ,
                DomicileCountryName ,
                DomicileState ,
                DomicileStateName ,
                PostalCode ,
                Fortune500 ,
                NAIC ,
                MarketCapital ,
                AnnualRevenue ,
                DunnandBradstreetNumber ,
                PhoneNumber ,
                FaxNumber ,
                SICCode ,
                Ticker ,
                AMBestRating ,
                BrokerFlag ,
                InsurerFlag ,
                AssuredFlag ,
                RSCBrokerFlag ,
                OriginalBrokerFlag ,
                CaptiveFlag ,
                ReassuredFlag ,
                ParticipantFlag ,
                RPIIFlag ,
                RPIIEffectiveFrom ,
                RPIIEffectiveTo ,
                ParentDBNumber ,
                ClaimantFlag ,
                CLM_AssuredFlag ,
                CLM_LossBrokerFlag ,
                PayeeFlag ,
                SettlementFlag ,
                TransactionBrokerFlag ,
                TransactionInsurerFlag ,
                TransactionAssuredFlag ,
                SL_Licence_No ,
                SLA_Number ,
                TotRevenue ,
                ULCarrierFlag ,
                EMailAddress ,
                Zone ,
                DRBrokerType ,
                DRBrokerDesignation ,
                DRPartnerType ,
                DRNotForProfitFlag
				)

		SELECT 
				--'WEB' + ISNULL(Acct.AccountCode, '-9999') AS CompanyCode

          REPLACE((CASE WHEN Acct.AccountCode IS NULL THEN '-9999'
          WHEN Acct.AccountCode = '' THEN '-9999'
          WHEN LEN(Acct.AccountCode) > 7 THEN LEFT(Acct.AccountCode, 10)
          ELSE 'WEB' + Acct.AccountCode END), '*', '') AS CompanyCode

			   ,COALESCE(Acct.CompanyName, Acct.AccountName, 'Uncoded') AS CompanyName
			   ,COALESCE(Acct.CompanyName, acct.AccountName, 'Uncoded') AS LegalName
			   ,SUBSTRING(ISNULL(NULLIF(Acct.Address1, '') + ', ', '') + ISNULL(NULLIF(Acct.Address2, '') + ', ', '') + ISNULL(NULLIF(Acct.Address3, '') + ', ', '') + ISNULL(NULLIF(Acct.Address4, '') + ', ', '') + ISNULL(Acct.PostCode, ''),1,200) AS [Address] --CDA
			   ,SUBSTRING(ISNULL(NULLIF(Acct.Address1, '') + ', ', '') + ISNULL(NULLIF(Acct.Address2, '') + ', ', '') + ISNULL(NULLIF(Acct.Address3, '') + ', ', '') + ISNULL(NULLIF(Acct.Address4, '') + ', ', '') + ISNULL(Acct.PostCode, ''),1,200) AS [Address] --CDA
			   ,ISNULL(NULLIF(Acct.Address1, ''), 'Uncoded') AS AddressLine1
			   ,ISNULL(NULLIF(Acct.Address2, ''), 'Uncoded') AS AddressLine2
			   ,ISNULL(NULLIF(Acct.Address3, ''), 'Uncoded') AS AddressLine3
			   ,ISNULL(NULLIF(Acct.Address4, ''), 'Uncoded') AS AddressLine4
			   ,'Uncoded' AS AddressLine5
			   ,'EUROP' AS DomicileRegion
			   ,'EUROPE' AS DomicileRegionName
			   ,ISNULL(DomCtr.CountryCode, 'UK') AS DomicileCountry
			   ,ISNULL(DomCtr.CountryName, 'UNITED KINGDOM') AS DomicileCountryName
			   ,'Uncoded' AS DomicileState
			   ,'Uncoded' AS DomicileStateName
			   ,ISNULL(PostCode, 'Uncoded') AS PostalCode
			   ,'Uncoded' AS Fortune500
			   ,ISNULL(ai.EDW_NAIC_Code, '-9999') AS NAIC
			   ,'Uncoded' AS MarketCapital
			   ,'Uncoded' AS AnnualRevenue
			   ,'Uncoded' AS DunnandBradstreetNumber
			   ,ISNULL(AcctCtc.Phone, 'Uncoded') AS PhoneNumber
			   ,ISNULL(AcctCtc.Fax, 'Uncoded') AS FaxNumber
			   ,'Uncoded' AS SICCode
			   ,'Uncoded' AS Ticker
			   ,'Uncoded' AS AMBestRating
			   ,CASE WHEN AccountGroupCode IN ('Brokers', 'BROKER', 'AWEBROKER', 'COMMISSION', 'INSURERS') THEN 'Y' ELSE 'N' END AS BrokerFlag
			   ,CASE WHEN AccountGroupCode IN ('AWAC', 'INSURERS') AND Acct.AccountCode IN ('ABBEY','ARAG') THEN 'Y' ELSE 'N' END AS InsurerFlag
			   ,CASE WHEN AccountGroupCode  IN ('Insured', 'CLIENT') THEN 'Y' ELSE 'N' END AS AssuredFlag
			   ,CASE WHEN AccountGroupCode IN ('Brokers', 'BROKER', 'AWEBROKER', 'COMMISSION', 'INSURERS') THEN 'Y' ELSE 'N' END AS RSCBrokerFlag
			   ,CASE WHEN AccountGroupCode IN ('Brokers', 'BROKER', 'AWEBROKER', 'COMMISSION', 'INSURERS') THEN 'Y' ELSE 'N' END AS OriginalBrokerFlag
			   ,'N' AS CaptiveFlag
			   ,'N' AS ReassuredFlag
			   ,'N' AS ParticipantFlag
			   ,'N' AS RPIIFlag
			   ,'01/01/1900' AS RPIIEffectiveFrom
			   ,'01/01/1900' AS RPIIEffectiveTo
			   ,'Uncoded' AS ParentDBNumber
			   ,CASE WHEN ClmClt.ClientCode IS NOT NULL THEN 'Y' ELSE 'N' END AS ClaimantFlag
			   ,'N' AS CLM_AssuredFlag
			   ,'N' AS CLM_LossBrokerFlag
			   ,CASE WHEN payee.PayeeCode IS NOT NULL THEN 'Y' ELSE 'N' END AS PayeeFlag
			   ,'N' AS SettlementFlag
			   ,CASE WHEN AccountGroupCode IN ('Brokers', 'BROKER', 'AWEBROKER', 'COMMISSION', 'INSURERS') THEN 'Y' ELSE 'N' END AS TransactionBrokerFlag
			   ,CASE WHEN AccountGroupCode IN ('AWAC', 'INSURERS') AND Acct.AccountCode IN ('ABBEY','ARAG') THEN 'Y' ELSE 'N' END AS TransactionInsurerFlag
			   ,CASE WHEN AccountGroupCode  IN ('Insured', 'CLIENT') THEN 'Y' ELSE 'N' END AS TransactionAssuredFlag
			   ,'Uncoded' AS SL_Licence_No
			   ,'Uncoded' AS SLA_Number
			   ,'Uncoded' AS TotRevenue
			   ,'N' AS ULCarrierFlag
			   ,ISNULL(AcctCtc.Email, 'Uncoded') AS EMailAddress
			   ,'Uncoded' AS Zone
			   ,'Uncoded' AS DRBrokerType
			   ,'Uncoded' AS DRBrokerDesignation
			   ,'Uncoded' AS DRPartnerType
			   ,'Uncoded' AS DRNotForProfitFlag
		FROM	AW_STG.websure.qryEDW_Account Acct
					LEFT JOIN DM_DataStandard.websure.Country Ctr ON Acct.AddressCountryCode = Ctr.Description
					LEFT JOIN EDW_Staging.dbo.STG_CBE_DomicileCountry DomCtr ON Ctr.CodeValue = DomCtr.CountryCode
          --duplicate contacts
					LEFT JOIN (SELECT MIN(AccountCode) AS AccountCode, MIN(Name) AS Name, MIN(Phone) AS Phone, MIN(Fax) AS Fax, MIN(Email) AS Email FROM aw_stg.websure.qryEDW_AccountContact) AcctCtc ON Acct.AccountCode = AcctCtc.AccountCode
					--The entity is a claimant if the account is listed as a client in the claims fact
					LEFT JOIN (SELECT DISTINCT ClientCode FROM aw_stg.websure.qryEDW_ClaimTransactions) ClmClt ON Acct.AccountCode = ClmClt.ClientCode
          --naic
          LEFT JOIN DM_DataStandard.[websure].[Industry] ai ON ai.WebsureIndustryCode = Acct.Industry
		  
		  -- Payee
		  LEFT JOIN (SELECT DISTINCT nlt.AccountCode as PayeeCode
					 FROM aw_stg.websure.qryEDW_ClaimTransactions ctt
					 LEFT JOIN aw_stg.websure.qryEDW_NLTransactions nlt on nlt.ClaimCode = ctt.ClaimCode and convert(varchar(10),nlt.PaymentRef) = convert(varchar(10),ctt.TransRef) and nlt.AccountCode <> 'AW'
					 INNER JOIN aw_stg.websure.qryEDW_Account lkpPy on lkpPy.AccountCode = nlt.AccountCode) payee ON acct.AccountCode = payee.PayeeCode

          WHERE 1 = 1
          --AND Acct.AccountGroupCode IN ( 'BANK', 'BROKER', 'AWEBROKER', 'WRITEOFF', 'COMMISSION', 'INSURERS' )
          AND Acct.StatusCodeName NOT LIKE 'Cancelled%'



		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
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


