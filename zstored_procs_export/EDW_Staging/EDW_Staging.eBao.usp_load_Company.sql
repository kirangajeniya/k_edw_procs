-- Database: EDW_Staging
-- Schema: eBao
-- Procedure: usp_load_Company


CREATE PROCEDURE eBao.usp_load_Company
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

	
		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'EBAO';
	
	    DECLARE @DaysToStage INT,@stagingdate DATETIME
		SELECT @DaysToStage=control_value_int FROM EDW_PREPROD.edw2.build_control WHERE  control_name='edw2_eBao_days_to_stage'
		SELECT @stagingdate=DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@DaysToStage,GETDATE())), 0)	

    	TRUNCATE TABLE EDW_Staging.eBao.Company;

        BEGIN TRANSACTION; 
		
		;WITH CLAIMANTS_BASE AS (
		SELECT
			IIF(SUBCLAIM.region_source=1,CAST(SUBCLAIM.claimant_id AS VARCHAR(30)),CAST(SUBCLAIM.claimant_id AS VARCHAR(30))+'_'+FORMAT(SUBCLAIM.region_source,'00','en-US')) AS claimant_id,
			TRIM(SUBCLAIM.claimant_name) claimant_name,
			TRIM(address.address_line_1)address_line_1,
			TRIM(address.address_line_2)address_line_2,
			TRIM(address.address_line_3)address_line_3,
			address.city,
			address.state,
			address.post_code,
			address.full_address,
			address.country,
			ADDRESS.is_primary_address,
			PARTY_CONTACT.business_tel,
			PARTY_CONTACT.fax,
			PARTY_CONTACT.home_tel,
			ROW_NUMBER() OVER(PARTITION BY SUBCLAIM.region_source,SUBCLAIM.claimant_id ORDER BY SUBCLAIM.update_time DESC,ADDRESS.is_primary_address DESC,ADDRESS.update_time DESC) AS RN
		FROM AW_SRC.ebao.claim_t_clm_object AS SUBCLAIM	
		INNER JOIN AW_SRC.ebao.claim_t_clm_case AS CLAIM ON CLAIM.case_id = SUBCLAIM.case_id AND CLAIM.region_source = SUBCLAIM.region_source
		LEFT JOIN AW_SRC.ebao.claim_T_CLM_PARTY AS PARTY ON SUBCLAIM.claimant_id =  PARTY.PARTY_ID  AND PARTY.case_id = SUBCLAIM.case_id AND SUBCLAIM.region_source =  PARTY.region_source
		LEFT JOIN AW_SRC.ebao.claim_T_INT_ADDRESS AS ADDRESS_LOOKUP
					ON ADDRESS_LOOKUP.SOURCE_ID = PARTY.PTY_PARTY_ID
					AND ADDRESS_LOOKUP.region_source = PARTY.region_source
					AND ADDRESS_LOOKUP.address_page_type = 'PARTY_PAGE'
		LEFT JOIN AW_SRC.ebao.address_t_pub_address AS ADDRESS
					ON ADDRESS.ADDRESS_ID = ADDRESS_LOOKUP.T_ADDRESS_ID	
					AND ADDRESS.region_source= ADDRESS_LOOKUP.region_source
					--AND ADDRESS.is_primary_address = 'Y'
		LEFT JOIN AW_SRC.ebao.claim_T_PTY_CONTACT AS PARTY_CONTACT
					ON PARTY_CONTACT.PARTY_ID = PARTY.PTY_PARTY_ID
					AND PARTY_CONTACT.region_source = PARTY.region_source
		WHERE CAST(CLAIM.product_code as VARCHAR(20)) <> '2020401'--EXCLUDE 'GENERIC PRODUCT' (PRODUCT_TYPE_CODE = 'GNRC')
		AND SUBCLAIM.STATUS_CODE IS NOT NULL
			  AND UPPER(SUBCLAIM.STATUS_CODE) NOT IN ('FNOL','REJECT','REJECTED')					
		      AND SUBCLAIM.claimant_id IS NOT NULL			
			  AND (CAST(SUBCLAIM.UPDATE_TIME AS DATETIME2) >= @stagingdate
			       OR
				   CAST(CLAIM.UPDATE_TIME AS DATETIME2) >= @stagingdate
				   )
		)
        INSERT  INTO EDW_Staging.eBao.Company (
						   [CompanyCode]
						  ,[CompanyName]
						  ,[LegalName]
						  ,[AddressName]
						  ,[Address]
						  ,[AddressLine1]
						  ,[AddressLine2]
						  ,[AddressLine3]
						  ,[AddressLine4]
						  ,[AddressLine5]
						  ,[DomicileRegion]
						  ,[DomicileRegionName]
						  ,[DomicileCountry]
						  ,[DomicileCountryName]
						  ,[DomicileState]
						  ,[DomicileStateName]
						  ,[PostalCode]
						  ,[Fortune500]
						  ,[NAIC]
						  ,[MarketCapital]
						  ,[AnnualRevenue]
						  ,[DunnandBradstreetNumber]
						  ,[PhoneNumber]
						  ,[FaxNumber]
						  ,[SICCode]
						  ,[Ticker]
						  ,[AMBestRating]
						  ,[BrokerFlag]
						  ,[InsurerFlag]
						  ,[AssuredFlag]
						  ,[RSCBrokerFlag]
						  ,[OriginalBrokerFlag]
						  ,[CaptiveFlag]
						  ,[ReassuredFlag]
						  ,[ParticipantFlag]
						  ,[RPIIFlag]
						  ,[RPIIEffectiveFrom]
						  ,[RPIIEffectiveTo]
						  ,[ParentDBNumber]
						  ,[ClaimantFlag]
						  ,[CLM_AssuredFlag]
						  ,[CLM_LossBrokerFlag]
						  ,[PayeeFlag]
						  ,[SettlementFlag]
						  ,[TransactionBrokerFlag]
						  ,[TransactionInsurerFlag]
						  ,[TransactionAssuredFlag]
						  ,[SL_Licence_No]
						  ,[SLA_Number]
						  ,[TotRevenue]
						  ,[ULCarrierFlag]
						  ,[EMailAddress]
						  ,[Zone]
						  ,[DRBrokerType]
						  ,[DRBrokerDesignation]
						  ,[DRPartnerType]
						  ,[DRNotForProfitFlag]
						  ,[BrokerTypeCode]
						  ,[BrokerType])

					SELECT DISTINCT 
						   cb.CLAIMANT_ID AS [CompanyCode],
						    ISNULL(cb.claimant_name,'Uncoded') AS [CompanyName],
						    ISNULL(cb.claimant_name,'Uncoded')AS [LegalName]
							,CAST(REPLACE(COALESCE(NULLIF(cb.FULL_ADDRESS,''),NULLIF(CONCAT_WS(',',cb.ADDRESS_LINE_1,cb.ADDRESS_LINE_2,cb.ADDRESS_LINE_3,cb.city,cb.state,cb.country,cb.post_code),''),'Uncoded'),',,',',')AS VARCHAR(200))  AS AddressName
							,CAST(REPLACE(COALESCE(NULLIF(cb.FULL_ADDRESS,''),NULLIF(CONCAT_WS(',',cb.ADDRESS_LINE_1,cb.ADDRESS_LINE_2,cb.ADDRESS_LINE_3,cb.city,cb.state,cb.country,cb.post_code),''),'Uncoded'),',,',',')AS VARCHAR(200))  AS Address
							,CAST(ISNULL(NULLIF(cb.ADDRESS_LINE_1,''),'Uncoded')AS VARCHAR(200)) AS AddressLine1
						    ,CAST(ISNULL(NULLIF(cb.ADDRESS_LINE_2,''),'Uncoded')AS VARCHAR(200)) AS AddressLine2
							,CAST(ISNULL(NULLIF(cb.ADDRESS_LINE_3,''),'Uncoded')AS VARCHAR(200)) AS AddressLine3
							,ISNULL(NULLIF(cb.city,''),'Uncoded') AS AddressLine4
							,ISNULL(NULLIF(cb.state,''),'Uncoded')  AS AddressLine5
							,'Uncoded' AS DomicileRegion
							,'Uncoded' AS DomicileRegionName
							,ISNULL(CAST(cm.MappedCountryCode AS VARCHAR(7)),'Uncoded') DomicileCountry
							,ISNULL(cm.CountryName,'Uncoded') AS DomicileCountryName
							,ISNULL(NULLIF(cb.state,''),'Uncoded') AS DomicileState
							,'Uncoded' AS DomicileStateName
							,ISNULL(NULLIF(cb.post_code,''),'Uncoded') AS PostalCode
							,'Uncoded' AS Fortune500
							,'Uncoded' AS NAIC
							,'Uncoded' AS MarketCapital
							,'Uncoded' AS AnnualRevenue
							,'Uncoded' AS DunnandBradstreetNumber
							,COALESCE(cb.BUSINESS_TEL,cb.HOME_TEL,'Uncoded') AS PhoneNumber
							,ISNULL(cb.FAX,'Uncoded') AS FaxNumber
						     ,'Uncoded' AS SICCode
							,'Uncoded' AS Ticker
							,'Uncoded' AS AMBestRating
							,'N' AS BrokerFlag
							,'N' AS InsurerFlag
							,'N' AS AssuredFlag
							,'N' AS RSCBrokerFlag
							,'N' AS OriginalBrokerFlag
							,'N' AS CaptiveFlag
							,'N' AS ReassuredFlag
							,'N' AS ParticipantFlag
							,'N' AS RPIIFlag
							,'Uncoded' AS RPIIEffectiveFrom
							,'Uncoded' AS RPIIEffectiveTo
							,'Uncoded' AS ParentDBNumber
							,'Y' AS ClaimantFlag
							,'N' AS CLM_AssuredFlag
							,'N' AS CLM_LossBrokerFlag
							,'N' AS PayeeFlag
							,'N' AS SettlementFlag
							,'N' AS TransactionBrokerFlag
							,'N' AS TransactionInsurerFlag
							,'N' AS TransactionAssuredFlag
							,'Uncoded' AS SL_Licence_No
							,'Uncoded' AS SLA_Number
							,'Uncoded' AS TotRevenue
							,'N' AS ULCarrierFlag
							,'Uncoded' AS EMailAddress
							,'Uncoded' AS Zone
							,'N' AS DRBrokerType
							,'Uncoded' AS DRBrokerDesignation
							,'Uncoded' AS DRPartnerType
							,'Uncoded' AS DRNotForProfitFlag
							,NULL AS BrokerTypeCode
							,NULL AS BrokerType
					FROM  CLAIMANTS_BASE cb					
					LEFT JOIN DM_DataStandard.eBao.CountryMap AS cm
					ON TRIM(cb.country)= cm.CountryCode 					
				    WHERE cb.rn=1;
	
     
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
