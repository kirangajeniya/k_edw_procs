-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_DRAGON_POLICY_IMVPD_YARDS_VEHICLES


CREATE PROCEDURE [dbo].[usp_load_LOOKUP_DRAGON_POLICY_IMVPD_YARDS_VEHICLES]
AS

 /***************************************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_DRAGON_POLICY_IMVPD_YARDS_VEHICLES
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_IMVPD_YARDS_VEHICLES.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		06/22/2015	Jerry Fernandez		 Initial version.  Separated each table load out of
	**                                   		EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   		into individual stored procs in EDW_PREPROD.
	**		12/15/2021	Sonal Pathak		 SD-149948 Adding three output columns for unicorn reporting fields
												Including CRAP in the TYPE filter
	
*************************************************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    begin try 

        BEGIN TRANSACTION

		
	TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IMVPD_YARDS_VEHICLES]

	INSERT INTO  [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IMVPD_YARDS_VEHICLES]
           ([PLCY_NBR]
           ,[SUBID]
           ,[DRAGON_OBJECT_ID]
           ,[USER_SESSION_ID]
           ,[TIMESTAMP]
           ,[TRANSACTION_ID]
           ,[TYPE]
           ,[YARD_ADDRESS]
           ,[VEH_DESC]
           ,[LIMIT]
           ,[DEDUCTIBLE]
           ,[RATE_FACTOR]
           ,[RATE_EXP_BASIS]
           ,[RATE_EXP_INC]
           ,[PREMIUM_INC]
		   ,[CRAP]
		   ,[REASONFORCRAPDESIGNATION]
		   ,[UNICORNREPORTING])
			SELECT 
			  att_plcy.PLCY_NBR as PLCY_NBR
					  , st.[SUBID]
					  , st.[DRAGON_OBJECT_ID]
					  , st.[USER_SESSION_ID]
					  , st.[TIMESTAMP]
					  , st.[TRANSACTION_ID]
					  , st.[TYPE]
					  , CASE WHEN [TYPE] ='IMVPD Locations Yard' THEN TEXT1 ELSE '' END as [YARD_ADDRESS]
					  , CASE WHEN [TYPE] ='IMVPD Specific Vehicles' THEN TEXT1 ELSE '' END as [VEH_DESC]
					  ,	TEXT2 as [LIMIT]
					  ,	TEXT3 as [DEDUCTIBLE]
					  ,	TEXT4 as [RATE_FACTOR]
					  ,	TEXT5 as [RATE_EXP_BASIS]
					  ,	NUMBER1 as [RATE_EXP_INC]
					  ,	NUMBER2 as [PREMIUM_INC]
					  , CASE WHEN [TYPE] ='CRAP' THEN TEXT1 ELSE '' END as [CRAP]
					  , CASE WHEN [TYPE] ='CRAP' THEN TEXT2 ELSE '' END as [REASONFORCRAPDESIGNATION]
					  , CASE WHEN [TYPE] ='CRAP' THEN TEXT3 ELSE '' END as [UNICORNREPORTING]
					  FROM
			SRC_DRW_DB.dbo.DW_POLICY_1TOM st
				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
							ON att_plcy.DR_SUBMISSIONID = st.[SUBID]
							AND att_plcy.END_DATE = '12/31/9999'
							WHERE   
							TYPE in ('IMVPD Specific Vehicles','IMVPD Locations Yard', 'CRAP')
							AND st.transaction_id = ( SELECT    MAX(ISNULL(y.transaction_id, 0))
									FROM  SRC_DRW_DB.dbo.DW_POLICY_1TOM y
									WHERE st.SUBID = y.SUBID
									AND TYPE IN (
									'IMVPD Locations Yard',
									'IMVPD Specific Vehicles', 
									'CRAP'
									) 
							)
							AND att_plcy.PLCY_NBR IS NOT NULL;
							
/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        exec etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = null,
            @pn_max_processed_event_id = @vn_max_event_id						
						
        commit transaction 

    end try

    begin catch
        
        if @@trancount > 0
            begin
                rollback transaction;
            end

        set @vdt_process_end_datetime = current_timestamp

        set @vs_user_message = 'Error: Loading destination_table_name between '
            + cast(@vn_last_processed_event_id + 1 as varchar) + ' and '
            + cast(@vn_max_event_id as varchar) + '.'

		/*Update etl_controller:*/

        exec etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        exec etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        set @vs_user_message = error_message();
        set @vn_error_severity = error_severity();
        set @vn_error_state = error_state();

        raiserror ( @vs_user_message, @vn_error_severity, @vn_error_state )

    end catch	

