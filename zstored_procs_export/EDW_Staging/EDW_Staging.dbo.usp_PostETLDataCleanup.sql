-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_PostETLDataCleanup



CREATE  PROCEDURE [dbo].[usp_PostETLDataCleanup]

AS

  /*****************************************************************************
            **   Name:  [dbo].[usp_PostETLDataCleanup]
            **   Desc:     updates table
            **   Tables:   edw_staging.dbo.STG_CBE_COMPANY
            **               
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    9Jan2012    Suzanne Hirbour       Conversion from legacy .sql file
            **
            **
 ******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
                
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

 IF NOT EXISTS (
                  SELECT etl_controller_key 
                  FROM   ETL.dbo.etl_controller
                  WHERE   process_name = @vs_process_name
                  )
                  
BEGIN
              
        SET @vs_user_message = 'Error: Initial logging failed '
            + @vs_process_name  + '.  Process was halted.'
                            
            /*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10 ;
			RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
END

ELSE
      
BEGIN


			BEGIN TRY 

					BEGIN TRANSACTION 
                                
                                            

-- New code added since SectionDetail Column used instead of Coverage
-- UPDATE STG_TDS_FINANCIALS 
-- SET PolicySectionDetailCode = LEFT(PolicyCoverageCode, 14);
-- GO



if not exists (select * from edw_staging.dbo.STG_CBE_TransactionType where transactiontypecode = 'CSH')
INSERT INTO edw_staging.dbo.STG_CBE_TransactionType
                      (TransactionTypeCode, TransactionTypeName)
VALUES     ('CSH','CASH')

if not exists (select * from edw_staging.dbo.STG_CBE_TransactionType where transactiontypecode = 'JNL')
INSERT INTO edw_staging.dbo.STG_CBE_TransactionType
                      (TransactionTypeCode, TransactionTypeName)
VALUES     ('JNL','JOURNAL')


-- tom quinn 07-28-2009 payee issue
INSERT INTO edw_staging.dbo.STG_CBE_COMPANY
                      (CompanyCode, CompanyName, LegalName, AddressName, DomicileRegion, DomicileCountry, DomicileState, [Address], PostalCode, Fortune500, NAIC, 
                      MarketCapital, AnnualRevenue, DunnandBradstreetNumber, PhoneNumber, FaxNumber, EMailAddress, BrokerFlag, InsurerFlag, AssuredFlag, RSCBrokerFlag, 
                      OriginalBrokerFlag, CaptiveFlag, ReassuredFlag, SICCode, ParticipantFlag, DomicileRegionName, DomicileCountryName, DomicileStateName, 
                      AddressLine1, AddressLine2, AddressLine3, AddressLine4, AddressLine5, ClaimantFlag, CLM_AssuredFlag, CLM_LossBrokerFlag, PayeeFlag, 
                      SettlementFlag, TransactionBrokerFlag, TransactionInsurerFlag, TransactionAssuredFlag, SL_Licence_No, SLA_Number, TotRevenue, ULCarrierFlag, Zone)

SELECT     tmp_Company8.CompanyCode, CompanyName, LegalName, AddressName, DomicileRegion, DomicileCountry, DomicileState, [Address], PostalCode, Fortune500, NAIC, 
                      MarketCapital, AnnualRevenue, DunnandBradstreetNumber, PhoneNumber, FaxNumber, EMailAddress, BrokerFlag, InsurerFlag, AssuredFlag, RSCBrokerFlag, 
                      OriginalBrokerFlag, CaptiveFlag, ReassuredFlag, SICCode, ParticipantFlag, DomicileRegionName, DomicileCountryName, DomicileStateName, 
                      AddressLine1, AddressLine2, AddressLine3, AddressLine4, AddressLine5, ClaimantFlag, CLM_AssuredFlag, CLM_LossBrokerFlag, PayeeFlag, 
                      SettlementFlag, TransactionBrokerFlag, TransactionInsurerFlag, TransactionAssuredFlag, SL_License_No, SLA_Number, TotRevenue, ULCarrierFlag, Zone
FROM         edw_staging.dbo.tmp_Company8 tmp_Company8 
where companycode in (select distinct payeecode 
						from EDW_Staging.dbo.STG_TDS_FINANCIALS
						where payeecode not in (select companycode 
												from edw_staging.dbo.stg_cbe_company 
												where payeeflag='y')
					)

UPDATE edw_staging.dbo.STG_CBE_Company 
	SET Zone = 'Uncoded'
where Zone = NULL 


-- dr broker type updates
update edw_staging.dbo.STG_CBE_Company
	set DRBrokerType = ty.BrokerType
from edw_staging.dbo.STG_CBE_Company co
		inner join edw_staging.dbo.MAP_CRM_Broker_Types ty
			on companycode = broker_code




-- country name
UPDATE edw_staging.dbo.STG_CBE_Company 
	SET DomicileCountryName = DOM_CTRY.CountryName 
FROM         edw_staging.dbo.STG_CBE_Company CO 
		INNER JOIN  edw_staging.dbo.STG_CBE_DomicileCountry DOM_CTRY 
			ON CO.DomicileCountry = DOM_CTRY.CountryCode


UPDATE edw_staging.dbo.STG_CBE_Company 
set Ticker			= edw_staging.dbo.IsNullOrBlank(Ticker, 'Uncoded')
	, AMBestRating	= edw_staging.dbo.IsNullOrBlank(AMBestRating, 'Uncoded')
	, ParentDBNumber	= edw_staging.dbo.IsNullOrBlank(ParentDBNumber, 'Uncoded')
	, SL_Licence_No	= edw_staging.dbo.IsNullOrBlank(SL_Licence_No, 'Uncoded')
	, SLA_Number		= edw_staging.dbo.IsNullOrBlank(SLA_Number, 'Uncoded') 
	, TotRevenue		= edw_staging.dbo.IsNullOrBlank(TotRevenue, 'Uncoded')
	, SettlementFlag	= edw_staging.dbo.IsNullOrBlank(SettlementFlag, 'N')
	, RPIIEffectiveFrom	= edw_staging.dbo.IsNullOrBlank(RPIIEffectiveFrom, '1/1/1900')
	, RPIIEffectiveTo		= edw_staging.dbo.IsNullOrBlank(RPIIEffectiveTo, '1/1/1900')
	, DRBrokerType		= edw_staging.dbo.IsNullOrBlank(DRBrokerType, 'Uncoded')
	, DRBrokerDesignation = edw_staging.dbo.IsNullOrBlank(DRBrokerDesignation, 'Uncoded')
	, DRPartnerType		= edw_staging.dbo.IsNullOrBlank(DRPartnerType, 'Uncoded')
	, DRNotForProfitFlag	= edw_staging.dbo.IsNullOrBlank(DRNotForProfitFlag, 'Uncoded')
	, Zone				= edw_staging.dbo.IsNullOrBlank(Zone, 'Uncoded')
	, AddressLine2		= isnull(AddressLine2,'')
	
	   /*Gather info for etl_controller*/
                                                
					SET @vn_rows_processed = ROWCOUNT_BIG()
					SET @vn_last_processed_event_id = SCOPE_IDENTITY()
					SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
					SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
													 @vn_max_event_id)
			                                         
					 SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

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
                ROLLBACK TRANSACTION ;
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

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

		END CATCH     

END





