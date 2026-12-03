-- Database: AW_STG
-- Schema: actuarial
-- Procedure: usp_load_sas_ul


CREATE PROCEDURE actuarial.usp_load_sas_ul
AS

	/*****************************************************************************
	*		Name:	actuarial.usp_load_sas_ul
	*		Desc:	Loads underlying layer tables used by the actuaries inside of SAS
	*		Tables:  
	*			actuarial.SAS_UL
	*
	*		Date:		    Author:			       Description:
	*		----------	------------	     ---------------------------------------
	*		09-Mar-2012	Tom Quinn		       Initial
  *   09/02/2014	Robert Mc Gonigle  Moving Actuarial SAS procs to AW_STG.
  *                                  Kanban #1217. AccuRev 905. INC0168107, CCB #4025.
	**	05/14/2015	Robert Mc Gonigle  Corrected error message as part of:
	**                                 AccuRev 1420, INC0206826, CCB #5116.  
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		
			-- Truncate table
			TRUNCATE TABLE actuarial.SAS_UL
 
			-- Load table
			INSERT INTO [AW_STG].[actuarial].[SAS_UL]
           ([PLCY_NBR]
           ,[DESCRIPTION]
           ,[EFF_DATE]
           ,[EXPIRY_DATE]
           ,[UL_CD]
           ,[UL_CARRIER_CODE]
           ,[CARRIERGROUP]
           ,[KNOWNAS]
           ,[AGGREGATE_LIMIT]
           ,[ANNUAL_AGGREGATE]
           ,[ATTACHMENT]
           ,[COMP_OPS_AGG]
           ,[DEFENSE_IN_OUT]
           ,[FF]
           ,[GN]
           ,[LIMIT]
           ,[LIMIT_PER_LOC]
           ,[OTHER_AGGREGATE]
           ,[PART_OF1]
           ,[PER_OCC]
           ,[UL_POL_NBR]
           ,[POL_CURR]
           ,[POLICY_FORM]
           ,[UL_PREMIUM]
           ,[UL_RATE_PER_MILLION])
           
			select distinct 
mpd.PLCY_NBR,
rsul.DESCRIPTION,
rsul.EFF_DATE, 
rsul.EXPIRY_DATE, 
rsul.UL_CD, 
attul.UL_CARRIER_CODE,
attul.CARRIERGROUP,
attul.KNOWNAS,
rsul.AGGREGATE_LIMIT,
rsul.ANNUAL_AGGREGATE,
rsul.ATTACHMENT, 
rsul.COMP_OPS_AGG, 
rsul.DEFENSE_IN_OUT, 
rsul.FF, 
rsul.GN, 
rsul.LIMIT, 
rsul.LIMIT_PER_LOC, 
rsul.OTHER_AGGREGATE, 
rsul.PART_OF1, 
rsul.PER_OCC, 
rsul.UL_POL_NBR, 
rsul.POL_CURR, 
rsul.POLICY_FORM, 
sum(rsul.UL_PREMIUM) as UL_PREMIUM, 
sum(rsul.UL_RATE_PER_MILLION) as UL_RATE_PER_MILLION
 from EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
 inner join EDW_PREPROD.WHSUSR.RS_DIRECT_UL rsul
 on rsul.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
 inner join  EDW_PREPROD.dbo.ATT_UL_CARRIER attul
  on attul.BE_ID = rsul.UL_CARRIER_OID
  where 1=1 and
  CARRIERGROUP is not null
  group by  mpd.PLCY_NBR,
 attul.UL_CARRIER_CODE,
attul.CARRIERGROUP,
attul.COMPANYLEGALNAME,
attul.KNOWNAS,
rsul.AGGREGATE_LIMIT,
rsul.ANNUAL_AGGREGATE,
rsul.ATTACHMENT, 
rsul.COMP_OPS_AGG, 
rsul.DEFENSE_IN_OUT, 
rsul.DESCRIPTION,
rsul.EFF_DATE, 
rsul.EXPIRY_DATE, 
rsul.FF, 
rsul.GN, 
rsul.LIMIT, 
rsul.LIMIT_PER_LOC, 
rsul.OTHER_AGGREGATE, 
rsul.PART_OF1, 
rsul.PER_OCC, 
rsul.UL_POL_NBR, 
rsul.POL_CURR, 
rsul.POLICY_FORM, 
rsul.UL_CD




 					
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,@v_max_event_id)

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
           @pn_rows_processed = @v_rows_processed,
           @pdt_data_datetime = @v_data_datetime,
           @pdt_process_start_datetime = @v_process_start_datetime,
           @pdt_process_end_datetime = @v_process_end_datetime,
           @pn_error_number = @v_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @v_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading fact table actuarial.SAS_UL for SAS Reporting'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team.'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	



