-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_PostETLDataCleanup_Claim



CREATE PROCEDURE [dbo].[usp_PostETLDataCleanup_Claim]

AS

  /*****************************************************************************
            **   Name:  [dbo].[usp_PostETLDataCleanup_Claim]
            **   Desc:     updates table
            **   Tables:   edw_staging.dbo.stg_clm_cbe_claim
            **               edw_staging.dbo.stg_clm_cbe_claimsection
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
                                
                                                                                              

update edw_staging.dbo.STG_CLM_CBE_Claim
	set evnt_dt = '01/01/1900'
where len(evnt_dt) <> 10

update edw_staging.dbo.STG_CLM_CBE_Claim
	set dt_loss_to = '01/01/1900'
where len(dt_loss_to) <> 10

update edw_staging.dbo.STG_CLM_CBE_Claim
	set dt_last_mvmt = '01/01/1900'
where len(dt_last_mvmt) <> 10

update edw_staging.dbo.STG_CLM_CBE_Claim
set next_rev_dt = '01/01/1900'
where len(next_rev_dt) <> 10

update edw_staging.dbo.STG_CLM_CBE_Claim 
set attach_dt ='08/30/2004'
where CLM_MST_REF IN ('C000852/002-001','C000852/002-002')


-- add dummy claim sections for those claims which are missing them
INSERT INTO edw_staging.dbo.STG_CLM_CBE_ClaimsSection
                      (CLM_CD
                      , SECT_CD
                      , SECT_NAME
                      , UALN_TYP
                      , PART_GRP_NUM
                      , MJR_PART_TYP_CD
                      , MJR_PART_TYP
                      , MVMT1_TYP1_LST_MVD_CD
                      , MVMT2_TYP1_LST_MVD_CD
                      , MVMT3_TYP1_LST_MVD_CD
                      , AUTH_BY_CD)

				SELECT     Claim.CLM_CD
						, Claim.CLM_CD + '100000' AS SECT_CD
						, 'Uncoded' AS SECT_NAME
						, 'Uncoded' AS UALN_TYP
						, 'Uncoded' AS PART_GRP_NUM
						,  - 9999 AS MJR_PART_TYP_CD
						, 'Uncoded' AS MJR_PART_TYP
						, - 9999 AS MVMT1_TYP1_LST_MVD_CD
						, - 9999 AS MVMT2_TYP1_LST_MVD_CD
						, - 9999 AS MVMT3_TYP1_LST_MVD_CD
						, - 9999 AS AUTH_BY_CD
				FROM         edw_staging.dbo.STG_CLM_CBE_ClaimsSection ClaimSection 
						RIGHT OUTER JOIN edw_staging.dbo.STG_CLM_CBE_Claim Claim 
							ON ClaimSection.CLM_CD = Claim.CLM_CD
				WHERE     (ClaimSection.CLM_CD IS NULL)

-- update handling branch
update edw_staging.dbo.stg_clm_cbe_claim
	set hndl_branch_cd = bm.SUNBranch
from edw_staging.dbo.stg_clm_cbe_claim clm
		left outer join edw_staging.dbo._USBranchMappings bm
			on clm.hndl_branch_cd = bm.branch
where clm.hndl_branch_cd <> bm.sunbranch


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




