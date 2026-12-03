-- Database: EDW_Staging
-- Schema: eBao_na
-- Procedure: usp_load_payee


CREATE PROCEDURE [eBao_na].[usp_load_payee]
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
        WHERE   source_name = 'EBAO NA';
	
        DECLARE @DaysToStage INT,@stagingdate DATETIME
		SELECT @DaysToStage=control_value_int FROM EDW_PREPROD.edw2.build_control WHERE  control_name='edw2_eBao_na_days_to_stage'
		SELECT @stagingdate=DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@DaysToStage,GETDATE())), 0)

    	TRUNCATE TABLE EDW_Staging.eBao_na.Payee;

        BEGIN TRANSACTION; 
		
		;WITH PAYEE_BASE AS (
		SELECT
			CAST(PAYEE.SETTLE_PAYEE_ID AS VARCHAR(30))+'_'+FORMAT(PAYEE.region_source,'00','en-US') AS SETTLE_PAYEE_ID,
			TRIM(PAYEE.payee_name) payee_name,
			TRIM(COALESCE(combined_ADDR.FULL_ADDRESS, Split_ADDR.FULL_ADDRESS,PAYEE.address))address,
			TRIM(COALESCE(combined_ADDR.ADDRESS_LINE_1, Split_ADDR.ADDRESS_LINE_1)) AS ADDRESS_LINE_1,
			TRIM(COALESCE(combined_ADDR.ADDRESS_LINE_2, Split_ADDR.ADDRESS_LINE_2)) AS ADDRESS_LINE_2,
			TRIM(COALESCE(combined_ADDR.ADDRESS_LINE_3, Split_ADDR.ADDRESS_LINE_3)) AS ADDRESS_LINE_3,
			TRIM(COALESCE(combined_ADDR.CITY, Split_ADDR.CITY)) AS CITY,
			TRIM(COALESCE(combined_ADDR.DISTRICT, Split_ADDR.DISTRICT)) AS DISTRICT,
			TRIM(COALESCE(combined_ADDR.SUB_DISTRICT, Split_ADDR.SUB_DISTRICT)) AS SUB_DISTRICT,			
			TRIM(COALESCE(combined_ADDR.STATE, Split_ADDR.STATE)) AS STATE,
			TRIM(COALESCE(combined_ADDR.POST_CODE, Split_ADDR.POST_CODE)) AS POST_CODE,
			TRIM(COALESCE(combined_ADDR.COUNTRY, Split_ADDR.COUNTRY)) AS COUNTRY,
			combined_ADDR.is_primary_address,
			CONTACT.business_tel,
			CONTACT.fax,
			CONTACT.home_tel,
			ROW_NUMBER() OVER(PARTITION BY PAYEE.region_source,PAYEE.SETTLE_PAYEE_ID ORDER BY PAYEE.update_time DESC,combined_ADDR.is_primary_address DESC,combined_ADDR.update_time DESC) AS RN
		FROM AW_SRC.eBao_na.claim_T_CLM_SETTLE_PAYEE AS PAYEE
					INNER JOIN AW_SRC.eBao_na.claim_t_clm_settle AS SETTLE
					ON SETTLE.settle_id = PAYEE.settle_id	AND SETTLE.region_source = PAYEE.region_source
					LEFT JOIN AW_SRC.eBao_na.claim_T_INT_ADDRESS AS INT_ADDR
						ON INT_ADDR.SOURCE_ID = PAYEE.SETTLE_ID
						AND INT_ADDR.SUB_SOURCE_ID = PAYEE.PAYEE_ID
						AND INT_ADDR.region_source = PAYEE.region_source
					LEFT JOIN AW_SRC.eBao_na.claim_T_CLM_PARTY AS PARTY
						ON PAYEE.PAYEE_ID = PARTY.PARTY_ID
						AND PAYEE.region_source = PARTY.region_source
					LEFT JOIN AW_SRC.eBao_na.claim_T_PTY_CONTACT AS CONTACT
						ON CONTACT.PARTY_ID = PARTY.PTY_PARTY_ID
						AND CONTACT.region_source = PARTY.region_source
					LEFT JOIN AW_SRC.eBao_na.address_T_PUB_ADDRESS AS combined_ADDR
						ON combined_ADDR.ADDRESS_ID = INT_ADDR.t_address_id
						AND combined_addr.region_source = INT_ADDR.region_source
					LEFT JOIN AW_SRC.eBao_na.address_T_PUB_ADDRESS AS Split_ADDR
						ON Split_ADDR.ADDRESS_ID = PAYEE.pty_address_id
						AND Split_ADDR.region_source = PAYEE.region_source
					WHERE SETTLE.settlement_no IS NOT NULL	
					AND EXISTS (
							SELECT 1 FROM 	AW_SRC.eBao_na.claim_t_clm_case AS claim					
							INNER JOIN AW_SRC.eBao_na.claim_t_clm_object AS SUBCLAIM
							ON claim.case_id = SUBCLAIM.case_id
							AND claim.region_source = SUBCLAIM.region_source
							WHERE claim.case_id = SETTLE.case_id
							AND claim.region_source = SETTLE.region_source
							AND CAST(claim.product_code as VARCHAR(20)) <> '2020401'--EXCLUDE 'GENERIC PRODUCT' (PRODUCT_TYPE_CODE = 'GNRC')
							AND SUBCLAIM.STATUS_CODE IS NOT NULL
							AND UPPER(SUBCLAIM.STATUS_CODE) NOT IN ('FNOL','REJECT','REJECTED')
					    )
					AND
					(
						(
								SETTLE.approve_date >= @stagingdate
								OR SETTLE.submit_date >= @stagingdate
								OR SETTLE.update_time >= @stagingdate
							)
						OR EXISTS (
							SELECT 1 FROM 	AW_SRC.eBao_na.claim_t_clm_case AS claim					
							INNER JOIN AW_SRC.eBao_na.claim_t_clm_object AS SUBCLAIM
							ON claim.case_id = SUBCLAIM.case_id
							AND claim.region_source = SUBCLAIM.region_source
							LEFT JOIN AW_SRC.eBao_na.claim_t_clm_item AS ITEM
								ON SUBCLAIM.object_id = ITEM.object_id
								AND SUBCLAIM.region_source = ITEM.region_source
							LEFT JOIN AW_SRC.eBao_na.claim_t_clm_settle_item AS SETTLE_ITEM
								ON SETTLE_ITEM.settle_payee_id = PAYEE.settle_payee_id
									AND ITEM.item_id = SETTLE_ITEM.item_id
									AND ITEM.region_source = SETTLE_ITEM.region_source
							WHERE claim.case_id = SETTLE.case_id
							AND claim.region_source = SETTLE.region_source
							AND CAST(claim.product_code as VARCHAR(20)) <> '2020401'--EXCLUDE 'GENERIC PRODUCT' (PRODUCT_TYPE_CODE = 'GNRC')
							AND SUBCLAIM.STATUS_CODE IS NOT NULL
							AND UPPER(SUBCLAIM.STATUS_CODE) NOT IN ('FNOL','REJECT','REJECTED')
							AND SETTLE_ITEM.update_time >= @stagingdate
						)
					)
		)	
        INSERT  INTO EDW_Staging.eBao_na.Payee (
			 CompanyCode
			,CompanyName
			,LegalName
			,AddressName
			,Address
			,AddressLine1
			,AddressLine2
			,AddressLine3
			,AddressLine4
			,AddressLine5
			,DomicileRegion
			,DomicileRegionName
			,DomicileCountry
			,DomicileCountryName
			,DomicileState
			,DomicileStateName
			,PostalCode
			,Fortune500
			,NAIC
			,MarketCapital
			,AnnualRevenue
			,DunnandBradstreetNumber
			,PhoneNumber
			,FaxNumber
			,SICCode
			,Ticker
			,AMBestRating
			,BrokerFlag
			,InsurerFlag
			,AssuredFlag
			,RSCBrokerFlag
			,OriginalBrokerFlag
			,CaptiveFlag
			,ReassuredFlag
			,ParticipantFlag
			,RPIIFlag
			,RPIIEffectiveFrom
			,RPIIEffectiveTo
			,ParentDBNumber
			,ClaimantFlag
			,CLM_AssuredFlag
			,CLM_LossBrokerFlag
			,PayeeFlag
			,SettlementFlag
			,TransactionBrokerFlag
			,TransactionInsurerFlag
			,TransactionAssuredFlag
			,SL_Licence_No
			,SLA_Number
			,TotRevenue
			,ULCarrierFlag
			,EMailAddress
			,Zone
			,DRBrokerType
			,DRBrokerDesignation
			,DRPartnerType
			,DRNotForProfitFlag
			,BrokerTypeCode
			,BrokerType
			,payee_flag
						  )

					SELECT  
						   DISTINCT
							 p.SETTLE_PAYEE_ID AS CompanyCode
							,ISNULL(p.PAYEE_NAME,'Uncoded') AS CompanyName
							,ISNULL(p.PAYEE_NAME,'Uncoded') AS  LegalName
							,CAST(ISNULL(p.address,'Uncoded') AS VARCHAR(200)) AS AddressName
							,CAST(ISNULL(p.address,'Uncoded') AS VARCHAR(200)) AS Address
							,ISNULL(NULLIF(p.ADDRESS_LINE_1,''),'Uncoded') AS AddressLine1
							,ISNULL(NULLIF(p.ADDRESS_LINE_2,''),'Uncoded') AS AddressLine2
							,ISNULL(NULLIF(p.ADDRESS_LINE_3,''),'Uncoded') AS AddressLine3
							,ISNULL(NULLIF(p.city,''),'Uncoded') AS AddressLine4
							,ISNULL(NULLIF(p.DISTRICT,''),'Uncoded')  AS AddressLine5
							,'Uncoded' AS DomicileRegion
							,'Uncoded' AS DomicileRegionName
							,ISNULL(CAST(cm.MappedCountryCode AS VARCHAR(7)),'Uncoded') DomicileCountry
							,ISNULL(cm.CountryName,'Uncoded') AS DomicileCountryName
						    ,ISNULL(NULLIF(p.state,''),'Uncoded')AS DomicileState
							,'Uncoded' AS DomicileStateName
						   ,ISNULL(NULLIF(p.post_code,''),'Uncoded') AS PostalCode
							,'Uncoded' AS Fortune500
							,'Uncoded' AS NAIC
							,'Uncoded' AS MarketCapital
							,'Uncoded' AS AnnualRevenue
							,'Uncoded' AS DunnandBradstreetNumber
							,COALESCE(p.BUSINESS_TEL,p.HOME_TEL,'Uncoded') AS PhoneNumber
							,ISNULL(p.FAX,'Uncoded') AS FaxNumber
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
							,'N' AS ClaimantFlag
							,'N' AS CLM_AssuredFlag
							,'N' AS CLM_LossBrokerFlag
							,'Y' AS PayeeFlag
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
							,'Y' AS payee_flag

					FROM PAYEE_BASE p
					LEFT JOIN DM_DataStandard.eBao_na.CountryMap AS cm
						ON p.COUNTRY = cm.CountryCode ;
	---Stage GST Payees
			;WITH GST_PAYEE_BASE AS (
		SELECT
			CAST(ISNULL(PAYEE.settle_payee_id,PARTY.party_id) AS VARCHAR(30))+'_'+FORMAT([PARTY].region_source,'00','en-US') AS SETTLE_PAYEE_ID,
			ISNULL(PARTY.party_name,PAYEE.payee_name) AS payee_name,
			TRIM(COALESCE(Split_ADDR.FULL_ADDRESS,PAYEE.address))address,
			Split_ADDR.ADDRESS_LINE_1 AS ADDRESS_LINE_1,
			Split_ADDR.ADDRESS_LINE_2 AS ADDRESS_LINE_2,
			Split_ADDR.ADDRESS_LINE_3 AS ADDRESS_LINE_3,
			Split_ADDR.CITY AS CITY,
			Split_ADDR.DISTRICT AS DISTRICT,
			Split_ADDR.SUB_DISTRICT AS SUB_DISTRICT,			
			Split_ADDR.STATE AS STATE,
			Split_ADDR.POST_CODE AS POST_CODE,
			Split_ADDR.COUNTRY AS COUNTRY,
			[Split_ADDR].[is_primary_address],
			'Uncoded' AS business_tel,
			'Uncoded' AS fax,
			'Uncoded' AS home_tel,
			ROW_NUMBER() OVER(PARTITION BY [PARTY].[region_source],PAYEE.region_source ORDER BY PARTY.insert_time,PAYEE.insert_time) AS RN
			FROM AW_SRC.eBao_na.claim_T_CLM_PARTY PARTY
			LEFT JOIN AW_SRC.eBao_na.claim_T_CLM_SETTLE_PAYEE AS PAYEE
				ON PAYEE.PAYEE_ID = PARTY.PARTY_ID
				AND PAYEE.region_source = PARTY.region_source
			LEFT JOIN AW_SRC.eBao_na.address_T_PUB_ADDRESS AS Split_ADDR
						ON Split_ADDR.ADDRESS_ID = party.pty_address_id
						AND Split_ADDR.region_source = party.region_source
			WHERE PARTY.[region_source] IN (01,03)
			AND ((PARTY.region_source = 03 AND PARTY.party_name ='ATO' OR PAYEE.payee_name LIKE '%ATO%')
			     OR
				 (PARTY.region_source = 01 AND  PARTY.party_name ='IRAS' OR PAYEE.payee_name LIKE '%IRAS%')
				 )
			AND PARTY.party_role = '10'--Government Agencies
			AND
					(
						[PARTY].[insert_time] >= @stagingdate
						OR COALESCE([PARTY].[update_time],[PAYEE].update_time) >= @stagingdate
					)
		)	
        INSERT  INTO EDW_Staging.eBao_na.Payee (
			 CompanyCode
			,CompanyName
			,LegalName
			,AddressName
			,Address
			,AddressLine1
			,AddressLine2
			,AddressLine3
			,AddressLine4
			,AddressLine5
			,DomicileRegion
			,DomicileRegionName
			,DomicileCountry
			,DomicileCountryName
			,DomicileState
			,DomicileStateName
			,PostalCode
			,Fortune500
			,NAIC
			,MarketCapital
			,AnnualRevenue
			,DunnandBradstreetNumber
			,PhoneNumber
			,FaxNumber
			,SICCode
			,Ticker
			,AMBestRating
			,BrokerFlag
			,InsurerFlag
			,AssuredFlag
			,RSCBrokerFlag
			,OriginalBrokerFlag
			,CaptiveFlag
			,ReassuredFlag
			,ParticipantFlag
			,RPIIFlag
			,RPIIEffectiveFrom
			,RPIIEffectiveTo
			,ParentDBNumber
			,ClaimantFlag
			,CLM_AssuredFlag
			,CLM_LossBrokerFlag
			,PayeeFlag
			,SettlementFlag
			,TransactionBrokerFlag
			,TransactionInsurerFlag
			,TransactionAssuredFlag
			,SL_Licence_No
			,SLA_Number
			,TotRevenue
			,ULCarrierFlag
			,EMailAddress
			,Zone
			,DRBrokerType
			,DRBrokerDesignation
			,DRPartnerType
			,DRNotForProfitFlag
			,BrokerTypeCode
			,BrokerType
			,payee_flag
						  )

					SELECT  
						   DISTINCT
							 p.SETTLE_PAYEE_ID AS CompanyCode
							,ISNULL(p.PAYEE_NAME,'Uncoded') AS CompanyName
							,ISNULL(p.PAYEE_NAME,'Uncoded') AS  LegalName
							,CAST(ISNULL(p.address,'Uncoded') AS VARCHAR(200)) AS AddressName
							,CAST(ISNULL(p.address,'Uncoded') AS VARCHAR(200)) AS Address
							,ISNULL(NULLIF(p.ADDRESS_LINE_1,''),'Uncoded') AS AddressLine1
							,ISNULL(NULLIF(p.ADDRESS_LINE_2,''),'Uncoded') AS AddressLine2
							,ISNULL(NULLIF(p.ADDRESS_LINE_3,''),'Uncoded') AS AddressLine3
							,ISNULL(NULLIF(p.city,''),'Uncoded') AS AddressLine4
							,ISNULL(NULLIF(p.DISTRICT,''),'Uncoded')  AS AddressLine5
							,'Uncoded' AS DomicileRegion
							,'Uncoded' AS DomicileRegionName
							,ISNULL(CAST(cm.MappedCountryCode AS VARCHAR(7)),'Uncoded') DomicileCountry
							,ISNULL(cm.CountryName,'Uncoded') AS DomicileCountryName
						    ,ISNULL(NULLIF(p.state,''),'Uncoded')AS DomicileState
							,'Uncoded' AS DomicileStateName
						   ,ISNULL(NULLIF(p.post_code,''),'Uncoded') AS PostalCode
							,'Uncoded' AS Fortune500
							,'Uncoded' AS NAIC
							,'Uncoded' AS MarketCapital
							,'Uncoded' AS AnnualRevenue
							,'Uncoded' AS DunnandBradstreetNumber
							,COALESCE(p.BUSINESS_TEL,p.HOME_TEL,'Uncoded') AS PhoneNumber
							,ISNULL(p.FAX,'Uncoded') AS FaxNumber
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
							,'N' AS ClaimantFlag
							,'N' AS CLM_AssuredFlag
							,'N' AS CLM_LossBrokerFlag
							,'Y' AS PayeeFlag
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
							,'Y' AS payee_flag
					FROM GST_PAYEE_BASE p
					LEFT JOIN DM_DataStandard.eBao_na.CountryMap AS cm
						ON p.COUNTRY = cm.CountryCode 
					WHERE [p].[RN] =1
					AND NOT EXISTS (SELECT 1 FROM [EDW_Staging].[eBao_na].[Payee] AS [P2] where p2.[CompanyCode] = p.[SETTLE_PAYEE_ID]);
     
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
