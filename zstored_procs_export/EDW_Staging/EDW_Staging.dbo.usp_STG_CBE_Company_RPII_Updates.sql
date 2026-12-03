-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_STG_CBE_Company_RPII_Updates






CREATE PROCEDURE [dbo].[usp_STG_CBE_Company_RPII_Updates]
AS 

  /*****************************************************************************
            **   Name:  [dbo].[usp_STG_CBE_Company_RPII_Updates]
            **   Desc:     updates table
            **   Tables:   EDW_Staging.dbo.STG_CBE_Company 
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
Updates RPII Flag, ParentDBNUmber and effective dates
on the CBE_Company Table
*/


DECLARE @tmp_CompanyCBE TABLE (
	pkDBNumber	nvarchar(50)PRIMARY KEY	     	     	
	,RPIIEffectiveFrom char(16)	     	     	
	,RPIIEffectiveTo	char(16)    	     	
	,UltimateDBNumber nvarchar(106)	 
	) 
	
INSERT INTO @tmp_CompanyCBE
SELECT DISTINCT    rpii.pkDBNumber --as pkDBNumber, 
			, CONVERT(char(16), rpii.RPIIEffectiveFrom, 20) --AS RPIIEffectiveFrom, 
			, CONVERT(char(16), rpii.RPIIEffectiveTo, 20) --AS RPIIEffectiveTo, 
			, rpii.UltimateDBNumber
	
	FROM         EDW_Staging.dbo.MAP_RPIIParty rpii 
			INNER JOIN 	EDW_Staging.dbo.STG_CBE_Company 
			ON rpii.pkDBNumber = DunnandBradstreetNumber  
			
UPDATE EDW_Staging.dbo.STG_CBE_Company 
SET RPIIEffectiveFrom='01/01/1900',
	RPIIEffectiveTo='01/01/1900',
	RPIIFlag='N',
	ParentDBNumber='-9999'

-- RPII_Update_0
UPDATE  EDW_Staging.dbo.STG_CBE_Company 
Set RPIIEffectiveFrom=T.RPIIEffectiveFrom
	,RPIIEffectiveTo=T.RPIIEffectiveTo
	,RPIIFlag='Y'
	,ParentDBNumber=T.UltimateDBNumber
	FROM EDW_Staging.dbo.STG_CBE_Company
		INNER JOIN @tmp_CompanyCBE T
			ON T.pkDBNumber=DunnandBradstreetNumber			 	     	


/*this table does not exist*/
-- EDW_Staging.dbo.MAP_RPII_2005_Update_ParentDBNumber
/*UPDATE EDW_Staging.dbo.STG_CBE_Company 
Set 
RPIIFlag='Y',
ParentDBNumber=tmpCo1.ParentDBNumber
FROM
(SELECT     Ref, DB_Number, Subscriber, ParentDBNumber
FROM         EDW_Staging.dbo.MAP_RPII_2005_Update_ParentDBNumber) tmpCo1
where DunnandBradstreetNumber =tmpCo1.DB_Number
*/

-- Updated DB Number to be Uncoded
UPDATE    EDW_Staging.dbo.STG_CBE_Company
SET              DunnandBradstreetNumber = 'Uncoded'
WHERE     (DunnandBradstreetNumber LIKE '0000%')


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




