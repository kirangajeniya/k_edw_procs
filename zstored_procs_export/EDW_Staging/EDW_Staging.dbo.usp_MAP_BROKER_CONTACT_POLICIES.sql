-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_MAP_BROKER_CONTACT_POLICIES



CREATE PROCEDURE [dbo].[usp_MAP_BROKER_CONTACT_POLICIES]
AS 

  /*****************************************************************************
            **   Name: [dbo].[usp_MAP_BROKER_CONTACT_POLICIES]
            **   Desc:     updates table
            **   Tables:   EDW_STAGING.dbo.MAP_BROKER_CONTACT_POLICIES 
            **			EDW_STAGING.dbo.STG_CBE_Policy      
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
                                




TRUNCATE TABLE EDW_STAGING.dbo.MAP_BROKER_CONTACT_POLICIES 

INSERT INTO [EDW_Staging].[dbo].[MAP_BROKER_CONTACT_POLICIES]
           ([MasterNumber]
           ,[MasterSequence]
           ,[PolicyCode]
           ,[ContactNameCode]
           ,[ContactName]
           ,[PolicyNumber]
           ,[BrokerNameCode]
           ,[BranchName]
           ,[ContactLastName]
           ,[ContactTitle]
           ,[ContactFirstName]
           ,[Phone]
           ,[Email]
           ,[BrokerName])
	
		SELECT DISTINCT LTRIM(RTRIM(ZUNI.NIMANU)) --AS MasterNumber ,
						, LTRIM(RTRIM(ZUNI.NIMASE)) --AS MasterSequence ,
						, LTRIM(RTRIM(ZUNI.NIMANU)) + LTRIM(RTRIM(ZUNI.NIMASE)) --AS PolicyCode ,
						, LTRIM(RTRIM(ZNNA.NANACD)) --AS ContactNameCode ,
						, LTRIM(RTRIM(ZNNA.NANANM)) --AS ContactName ,
						, LTRIM(RTRIM(ZUMA.MAPORF)) --AS PolicyNumber ,
						, LTRIM(RTRIM(ZUMA.MABRNC)) --AS BrokerNameCode ,
						, LTRIM(RTRIM(ZUMA.MAMABN)) --AS BranchName ,
						, LTRIM(RTRIM(ZNNP.NPNPN1)) --AS ContactLastName ,
						, LTRIM(RTRIM(ZNNP.NPTINM)) --AS ContactTitle ,
						, LTRIM(RTRIM(ZNNP.NPNPN2)) --AS ContactFirstName ,
						, LTRIM(RTRIM(ZNNP.NPTEAZ)) --AS Phone ,
						, LTRIM(RTRIM(ZNNP.NPMLAZ)) --AS Email ,
						, LTRIM(RTRIM(ZNNA_Broker.NANANM)) --AS BrokerName
		FROM    SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement ZUNI
					INNER JOIN SRC_GENIUS_DB.dbo.ZHNKDF00_NameUsageType ZHNK 
						ON ZUNI.NINUCD = ZHNK.NKNUCD
					INNER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name ZNNA 
						ON ZUNI.NINACD = ZNNA.NANACD
					INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
						ON ZUNI.NIMANU = ZUMA.MAMANU
                            AND ZUNI.NIMASE = ZUMA.MAMASE
					INNER JOIN SRC_GENIUS_DB.dbo.ZNNPDF00_PersonDetail ZNNP 
						ON ZNNA.NANACD = ZNNP.NPNACD
					INNER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name ZNNA_Broker 
						ON ZUMA.MABRNC = ZNNA_Broker.NANACD
		WHERE   ( ZUNI.NINUCD = 'BCO' )

UPDATE  EDW_STAGING.dbo.STG_CBE_Policy
SET     BrokerContact_BrokerCode = MAP.ContactNameCode
FROM    EDW_STAGING.dbo.MAP_BROKER_CONTACT_POLICIES MAP
			INNER JOIN EDW_STAGING.dbo.STG_CBE_Policy POL 
				ON MAP.PolicyCode = POL.PolicyCode

                                                                                                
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




