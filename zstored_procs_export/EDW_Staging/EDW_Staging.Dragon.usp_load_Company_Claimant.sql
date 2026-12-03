-- Database: EDW_Staging
-- Schema: Dragon
-- Procedure: usp_load_Company_Claimant

--	EDW-2128
CREATE PROCEDURE Dragon.usp_load_Company_Claimant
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
		
			DECLARE @DaysToStage INT
			SELECT @DaysToStage=control_value_int FROM EDW_PREPROD.edw2.build_control WHERE  control_name='edw2_dragon_days_to_stage'

			DELETE EDW_Staging.Dragon.Company WHERE ClaimantFlag='Y'

			INSERT INTO EDW_Staging.Dragon.Company
			(CompanyCode, CompanyName, LegalName, AddressName, Address, AddressLine1, AddressLine2, AddressLine3, AddressLine4, AddressLine5, DomicileRegion, 
			DomicileCountry, DomicileState, PostalCode, Fortune500, NAIC, MarketCapital, AnnualRevenue, DunnandBradstreetNumber, PhoneNumber, 
			FaxNumber, SICCode, Ticker, AMBestRating, BrokerFlag, InsurerFlag, AssuredFlag, RSCBrokerFlag, 
			OriginalBrokerFlag, CaptiveFlag, ReassuredFlag, ParticipantFlag, RPIIFlag, RPIIEffectiveFrom, RPIIEffectiveTo, 
			ParentDBNumber, ClaimantFlag, CLM_AssuredFlag, CLM_LossBrokerFlag, PayeeFlag, SettlementFlag, TransactionBrokerFlag, TransactionInsurerFlag, 
			TransactionAssuredFlag, SL_Licence_No, SLA_Number, TotRevenue, ULCarrierFlag, EMailAddress, Zone, DRBrokerType, DRBrokerDesignation, DRPartnerType, DRNotForProfitFlag)
			SELECT
				'DRCL' + CAST(CLAIMANT_ID as VARCHAR(10)) as CompanyCode,
				LTRIM(RTRIM(CLAIMANT_NAME)) as CompanyName,
				LTRIM(RTRIM(CLAIMANT_NAME)) as LegalName,
				LTRIM(RTRIM(ISNULL(ADDRESS1,''))) + ' ' + LTRIM(RTRIM(ISNULL(ADDRESS2,''))) as AddressName,
				LTRIM(RTRIM(ISNULL(ADDRESS1,''))) + ' ' + ISNULL(LTRIM(RTRIM(ADDRESS2)),'') + ' ' + ISNULL(LTRIM(RTRIM(CITY)),'') + ' ' + ISNULL(LTRIM(RTRIM(STATE_CODE)),'') + ' ' + ISNULL(LTRIM(RTRIM(ZIP_CODE)),'') + ' '  + LTRIM(RTRIM(ISNULL(COUNTRY_CODE,'')))  as Address,
				LTRIM(RTRIM(ISNULL(ADDRESS1,''))) as AddressLine1,
				LTRIM(RTRIM(ISNULL(ADDRESS2,''))) as AddressLine2,
				LTRIM(RTRIM(ISNULL(CITY,''))) as AddressLine3,
				LTRIM(RTRIM(ISNULL(STATE_CODE,''))) as AddressLine4,
				LTRIM(RTRIM(ISNULL(ZIP_CODE,''))) + ' ' + LTRIM(RTRIM(ISNULL(COUNTRY_CODE,''))) as AddressLine5,
				CLAIMANT_INT_REGION as DomicileRegion,
				COUNTRY_CODE as DomicileCountry,
				STATE_CODE as DomicileState,
				LTRIM(RTRIM(ISNULL(ZIP_CODE,'Uncoded'))) as PostalCode,
				'Uncoded' as Fortune500,
				'-9999' as NAIC,
				'Uncoded' as MarketCapital,
				'Uncoded' as AnnualRevenue,
				'Uncoded' as DunnandBradstreetNumber,
				LTRIM(RTRIM(ISNULL(HOME_PHONE,'Uncoded')))	as 	PhoneNumber,
				LTRIM(RTRIM(ISNULL(CLAIMANT_FAX,'Uncoded'))) as FaxNumber,
				'-9999' as SICCode,
				'Uncoded' as Ticker,
				'Uncoded' as AMBestRating,
				'N' as BrokerFlag,
				'N' as InsurerFlag,
				'N' as AssuredFlag,
				'N' as RSCBrokerFlag,
				'N' as OriginalBrokerFlag,
				'N' as CaptiveFlag,
				'N' as ReassuredFlag,
				'N' as ParticipantFlag,
				'N' as RPIIFlag,
				'01/01/1900' as RPIIEffectiveFrom,
				'01/01/1900' as RPIIEffectiveTo,
				'-9999' as ParentDBNumber,
				'Y' as ClaimantFlag,			            
				'N' as CLM_AssuredFlag,
				'N' as CLM_LossBrokerFlag,			            
				'N' as PayeeFlag,			            
				'N' as SettlementFlag,			            
				'N' as TransactionBrokerFlag,			            
				'N' as TransactionInsurerFlag,			            
				'N' as TransactionAssuredFlag,			            
				'Uncoded' as SL_Licence_No,			            
				'Uncoded' as SLA_Number,			            
				'Uncoded' as TotRevenue,			            
				'N' as ULCarrierFlag,			            
				'Uncoded' as EMailAddress,			            
				'Uncoded' as Zone,			            
				'Uncoded' as DRBrokerType,			            
				'Uncoded' as DRBrokerDesignation,			            
				'Uncoded' as DRPartnerType,			            
				'Uncoded' as DRNotForProfitFlag
			FROM
				SRC_DRW_DB.dbo.V_EDW_CLAIMANT_MASTER  
			WHERE EDIT_DATE >= DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@DaysToStage,GETDATE())), 0)

            UPDATE  EDW_Staging.Dragon.Company
            SET     domicilestate = '-9999'
            WHERE   ClaimantFlag = 'Y' and
                   (domicilestate IS NULL
                    OR domicilestate NOT IN (
                    SELECT  RISK_LOC_ST_CD
                    FROM    EDW_PREPROD.cognos.ATT_RISK_LOC_ST
                    WHERE	END_DATE = '12/31/9999'))

            UPDATE  EDW_Staging.Dragon.Company
            SET     domicilestatename = ds.BE_NAME
            FROM    EDW_Staging.Dragon.Company comp
                    INNER JOIN EDW_PREPROD.cognos.ATT_RISK_LOC_ST ds ON
						comp.domicilestate = ds.RISK_LOC_ST_CD and ds.END_DATE = '12/31/9999'
            WHERE   ClaimantFlag = 'Y'
            						
            UPDATE  EDW_Staging.Dragon.Company
            SET     DomicileCountry = '-9999'
            WHERE   ClaimantFlag = 'Y' and
                   (DomicileCountry IS NULL
                    OR DomicileCountry NOT IN (
                    SELECT  RISK_LOC_CTRY_CD
                    FROM    EDW_PREPROD.cognos.ATT_RISK_LOC_CTRY
                    WHERE	END_DATE = '12/31/9999'))

            UPDATE  EDW_Staging.Dragon.Company
            SET     DomicileCountryName = ds.BE_NAME
            FROM    EDW_Staging.Dragon.Company comp
                    INNER JOIN EDW_PREPROD.cognos.ATT_RISK_LOC_CTRY ds ON
						comp.DomicileCountry = ds.RISK_LOC_CTRY_CD and ds.END_DATE = '12/31/9999'
            WHERE   ClaimantFlag = 'Y'
            						
            UPDATE  EDW_Staging.Dragon.Company
            SET     DomicileRegion = '-9999'
            WHERE   ClaimantFlag = 'Y' and
                   (DomicileRegion IS NULL
                    OR DomicileRegion NOT IN (
                    SELECT  RISK_LOC_REG_CD
                    FROM    EDW_PREPROD.cognos.ATT_RISK_LOC_REG
                    WHERE	END_DATE = '12/31/9999'))

            UPDATE  EDW_Staging.Dragon.Company
            SET     DomicileRegionName = ds.BE_NAME
            FROM    EDW_Staging.Dragon.Company comp
                    INNER JOIN EDW_PREPROD.cognos.ATT_RISK_LOC_REG ds ON
						comp.DomicileRegion = ds.RISK_LOC_REG_CD and ds.END_DATE = '12/31/9999'
            WHERE   ClaimantFlag = 'Y'											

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

