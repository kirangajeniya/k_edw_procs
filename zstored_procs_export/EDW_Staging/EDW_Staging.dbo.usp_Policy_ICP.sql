-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_Policy_ICP



CREATE PROCEDURE [dbo].[usp_Policy_ICP]
AS 

  /*****************************************************************************
            **   Name:  [dbo].[usp_Policy_ICP]
            **   Desc:     updates table
            **   Tables:   EDW_STAGING.dbo.STG_CBE_Policy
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
                                

-- US/Europe ICP calculation
UPDATE 	EDW_STAGING.dbo.STG_CBE_Policy
	SET ICP=CASE WHEN Company_InsuredCode='NUIC' AND CAST(PolicyInceptionDate AS DATETIME)>'12/31/2006' AND PLCY_SD_AREA_3_CD='FL' 
				THEN 0.50
		   WHEN Company_InsuredCode IN ('AWAU','NUIC','AWACUS') AND ProductGroup_SectionCode IN (SELECT SectionCode FROM stg_cbe_productgroup WHERE (SectionName like '%Lexington%') OR (ProductDepartmentName like '%Lexington%')) AND PLCY_ASSMD_DIRECT_CD='A' AND (CAST(PolicyInceptionDate AS DATETIME) BETWEEN '07/01/2004' AND '12/31/2004') 
				THEN 0
		   WHEN Company_InsuredCode IN ('AWAR') AND LineOfBusinessCode IN ('C1A','ENERGY','ENER') AND CAST(PolicyInceptionDate AS DATETIME)  BETWEEN '10/01/2004' AND '05/31/2006' 
				THEN 14.0000/34.0000
		   WHEN Company_InsuredCode IN ('AWAR') AND LineOfBusinessCode IN ('C1A','ENERGY','ENER') AND CAST(PolicyInceptionDate AS DATETIME)  BETWEEN '06/01/2006' AND '05/31/2007' 
				THEN 21.5000/41.5000
		   WHEN Company_InsuredCode IN ('AWAR') AND LineOfBusinessCode IN ('C1A','ENERGY','ENER') AND CAST(PolicyInceptionDate AS DATETIME)  BETWEEN '06/01/2007' AND '12/31/2007' 
				THEN .80
	  	   WHEN Company_InsuredCode IN ('AWAR') AND CAST(PolicyInceptionDate AS DATETIME) BETWEEN '10/01/2004' AND '09/30/2005' 
	  			THEN 35.0000/55.0000
		   WHEN Company_InsuredCode IN ('AWAR') AND CAST(PolicyInceptionDate AS DATETIME)  BETWEEN '10/01/2005' AND '03/31/2006' 
				THEN 45.0000/65.0000
		   WHEN Company_InsuredCode IN ('AWAR') AND CAST(PolicyInceptionDate AS DATETIME)  BETWEEN '04/01/2006' AND '10/31/2006' 
				THEN 35.0000/55.0000
		   WHEN Company_InsuredCode IN ('AWAR') AND CAST(PolicyInceptionDate AS DATETIME)  < '10/01/2004' 
				THEN 0.8500
		   WHEN Company_InsuredCode IN ('AWAR') AND CAST(PolicyInceptionDate AS DATETIME)  BETWEEN '10/01/2004' AND '1/1/2008'  
				THEN 25.0000/45.0000
	 	   WHEN Company_InsuredCode IN ('AWAU','NUIC','AWACUS','AWAE') AND CAST(PolicyInceptionDate AS DATETIME)  < '1/1/2008' 
	 			THEN 0.85
	 	   WHEN Company_InsuredCode IN ('AWAE','AWAR') AND CAST(PolicyInceptionDate AS DATETIME)  > '12/31/2007' 
	 			THEN 0.85
	 	   WHEN Company_InsuredCode IN ('AWAU','NUIC','AWACUS') AND CAST(PolicyInceptionDate AS DATETIME)  > '12/31/2007' 
	 			THEN 0.70
			END
		,ICP_FLAG=CASE WHEN CAST(PolicyInceptionDate AS DATETIME)>'12/31/2007' 
						THEN 'Gross'
						ELSE 'Net'
						END 
FROM EDW_STAGING.dbo.STG_CBE_Policy STG_CBE_Policy 
		INNER JOIN 	EDW_STAGING.dbo.STG_CBE_Section  STG_CBE_Section 
				ON STG_CBE_Section.PolicyCode = STG_CBE_Policy.PolicyCode 
		INNER JOIN	EDW_STAGING.dbo.STG_CBE_SectionDetail_nocommas STG_CBE_SectionDetail 
				ON STG_CBE_SectionDetail.PolicyCode = STG_CBE_Section.PolicyCode

-- US/Europe ICP Special consideration policies that have a hard coded ICP amount
UPDATE	EDW_STAGING.dbo.STG_CBE_Policy
	SET	ICP=ICPValue
FROM EDW_STAGING.dbo.STG_CBE_Policy SP 
		INNER JOIN 	EDW_STAGING.dbo.STG_Policy_ICP_SpecialCases SC 
			ON SP.PolicyReferenceID=SC.PolicyReferenceID

UPDATE 	EDW_STAGING.dbo.STG_CBE_Policy
	SET ICP=1
WHERE 	Company_InsuredCode='AWAC'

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




