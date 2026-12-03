-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_Insert_Placeholder_Companies



CREATE PROCEDURE [dbo].[usp_Insert_Placeholder_Companies]
AS 

  /*****************************************************************************
            **   Name:  [dbo].[usp_Insert_Placeholder_Companies]
            **   Desc:     updates table
            **   Tables:   edw_staging.dbo.STG_CBE_Company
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
                                
                                            
/*
This code looks at the Reassured on policy and the original broker on the TDS and 
sees if there are issues with the company code not existing in Genius.
If it cannot find a matching record a placeholder with that 
name code in tmp_Company8 (the final table before data is loaded to STG_CBE_COMPANY)
will be added to stg_cbe_company
*/


DECLARE @CompanyCode VARCHAR(25)

DECLARE rsReassuredList CURSOR
FOR
    SELECT DISTINCT
            company_reassuredcode
    FROM    edw_staging.dbo.stg_cbe_policy
    WHERE   company_reassuredcode <> '-9999'
            AND company_reassuredcode NOT IN (
												SELECT  companycode
												FROM    edw_staging.dbo.tmp_Company8 
												UNION ALL
												SELECT CompanyCode 
												FROM EDW_Staging.dbo.STG_CBE_Company
												)
OPEN rsReassuredList  
FETCH NEXT FROM rsReassuredList INTO @CompanyCode

WHILE @@FETCH_STATUS = 0 
    BEGIN
        INSERT  INTO edw_staging.dbo.STG_CBE_Company
                ( CompanyCode ,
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
                  DomicileStateName ,
                  PayeeFlag ,
                  SettlementFlag ,
                  TransactionBrokerFlag ,
                  TransactionInsurerFlag ,
                  TransactionAssuredFlag
                )
        VALUES  ( @CompanyCode ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  '-9999' ,
                  'Uncoded' ,
                  '-9999' ,
                  'Uncoded' ,
                  '-9999' ,
                  '-9999' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  '-9999' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Y' ,
                  'N' ,
                  'N' ,
                  'Y' ,
                  'Y' ,
                  'N' ,
                  'Y' ,
                  'N' ,
                  'N' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Y' ,
                  'Y' ,
                  'Y' ,
                  'Uncoded' ,
                  'Y' ,
                  'Y' ,
                  'Y' ,
                  'N' ,
                  'Y'
                )
	
        FETCH NEXT FROM rsReassuredList INTO @CompanyCode
    END
CLOSE rsReassuredList
DEALLOCATE rsReassuredList

-- ORIG Brokers

DECLARE @BrkCompanyCode VARCHAR(25)

DECLARE rsOrigBrokerList CURSOR
FOR
    SELECT     DISTINCT
            OrigBrkrCode
    FROM    edw_staging.dbo.STG_TDS_Financials
    WHERE   ( OrigBrkrCode <> '-9999' )
            AND OrigBrkrCode NOT IN ( 
										SELECT    companycode
										FROM      edw_staging.dbo.tmp_Company8 
										UNION ALL
										SELECT CompanyCode 
										FROM EDW_Staging.dbo.STG_CBE_Company
										)
OPEN rsOrigBrokerList  
FETCH NEXT FROM rsOrigBrokerList INTO @BrkCompanyCode

WHILE @@FETCH_STATUS = 0 
    BEGIN
        INSERT  INTO edw_staging.dbo.STG_CBE_Company
                ( CompanyCode ,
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
                  DomicileStateName ,
                  PayeeFlag ,
                  SettlementFlag ,
                  TransactionBrokerFlag ,
                  TransactionInsurerFlag ,
                  TransactionAssuredFlag
                )
        VALUES  ( @BrkCompanyCode ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  '-9999' ,
                  'Uncoded' ,
                  '-9999' ,
                  'Uncoded' ,
                  '-9999' ,
                  '-9999' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  '-9999' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Y' ,
                  'N' ,
                  'N' ,
                  'Y' ,
                  'Y' ,
                  'N' ,
                  'Y' ,
                  'N' ,
                  'N' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Y' ,
                  'Y' ,
                  'Y' ,
                  'Uncoded' ,
                  'Y' ,
                  'Y' ,
                  'Y' ,
                  'N' ,
                  'Y'
                )
	
        FETCH NEXT FROM rsOrigBrokerList INTO @BrkCompanyCode
    END
CLOSE rsOrigBrokerList
DEALLOCATE rsOrigBrokerList


-- txn assureds
DECLARE @AsdCompanyCode VARCHAR(25)

DECLARE rsAsdList CURSOR
FOR
    SELECT DISTINCT
            ZSE0.E0PNSN
    FROM    SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader ZSE0
    WHERE   ZSE0.E0PNSN COLLATE database_default NOT IN (
														SELECT  TRANSACTION_ASSURED_CODE 
														FROM    EDW_PREPROD.dbo.ATT_TRANSACTION_ASSURED
														WHERE   END_DATE = '12/31/9999' )
		AND ZSE0.E0PNSN  NOT IN (												
	
														SELECT CompanyCode 
														FROM EDW_Staging.dbo.STG_CBE_Company
														)												
OPEN rsAsdList  
FETCH NEXT FROM rsAsdList INTO @AsdCompanyCode

WHILE @@FETCH_STATUS = 0 
    BEGIN
        INSERT  INTO edw_staging.dbo.STG_CBE_Company
                ( CompanyCode ,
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
                  DomicileStateName ,
                  PayeeFlag ,
                  SettlementFlag ,
                  TransactionBrokerFlag ,
                  TransactionInsurerFlag ,
                  TransactionAssuredFlag
                )
        VALUES  ( @AsdCompanyCode ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  '-9999' ,
                  'Uncoded' ,
                  '-9999' ,
                  'Uncoded' ,
                  '-9999' ,
                  '-9999' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  '-9999' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'N' ,
                  'N' ,
                  'Y' ,
                  'Y' ,
                  'Y' ,
                  'N' ,
                  'Y' ,
                  'N' ,
                  'N' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Uncoded' ,
                  'Y' ,
                  'Y' ,
                  'Y' ,
                  'Uncoded' ,
                  'Y' ,
                  'Y' ,
                  'N' ,
                  'N' ,
                  'Y'
                )
	
        FETCH NEXT FROM rsAsdList INTO @AsdCompanyCode
    END
CLOSE rsAsdList
DEALLOCATE rsAsdList



                                                                                                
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




