-- Database: ETL
-- Schema: Procede
-- Procedure: get_inward_bridge



CREATE PROCEDURE [Procede].[get_inward_bridge]
AS 

	/*****************************************************************************
	**		Name:	schemaname.sproc_name
	**		Desc:	add description here
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		01/31/2015	Neil Reilly		Performance changes to the inward premium package - remove subqueries
	**
	**		07/17/2023  Masha Shtaveman Do not reload inward_premium_stage2, keep historical data static 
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

	/*
	If data is valid and there is something to do... 
	*/

    BEGIN TRY 

        BEGIN TRANSACTION 

TRUNCATE TABLE EDW_Staging.Procede.inward_premium_stage1		
--TRUNCATE TABLE EDW_Staging.Procede.inward_premium_stage2

insert INTO EDW_Staging.Procede.inward_premium_stage1		
select ATT_AFF.MSTR_PLCY_NBR MasterPolicyNumber,Convert(Varchar(24),ATT_AFF.PLCY_NBR) AffiliatePolicyNumber,MPD.INSRD_CD MasterInsuredCode
               ,Convert(Varchar(5),LE_MAP.ProcedeLegalEntityCode + REPLICATE(' ',5 - LEN(Replace(LE_MAP.ProcedeLegalEntityCode,' ','-')))) ProcedeLegalEntityCode
                              ,ROW_NUMBER() OVER (PARTITION BY ATT_AFF.PLCY_NBR,ATT_AFF.MSTR_PLCY_NBR,MPD.INSRD_CD,MPD.PLCY_NBR,MPD.INCEPT__1 ORDER BY MPD.LAST_UPDT_DT Asc) as RowNumb                   
 
                              FROM 
                                   EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW ATT_AFF
                                        Inner Join EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_MAST
                                             on ATT_MAST.PLCY_NBR = ATT_AFF.MSTR_PLCY_NBR
                                        Inner Join EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
                                             on MPD.MSTR_PLCY_CD = ATT_MAST.MSTR_PLCY_CD
                                        INNER Join DM_DATASTANDARD.Procede.LegalEntityMap LE_MAP
                                             on LE_MAP.LegalEntityCode = MPD.INSRD_CD Collate SQL_Latin1_General_CP1_CI_AS
                                        where LE_MAP.Active = 1 
          
-- do not truncate and re-load table with historical data
--insert INTO EDW_Staging.Procede.inward_premium_stage2
--Select Distinct Inward_Risk_ID 
--From Procede.ARCH_InwardPremiumData ARCHTRAN
--                     Inner Join Procede.InwardBridge_Control IWB on IWB.RunNumber = ARCHTRAN.RunSequenceNumber
--        Where IWB.BridgeType_ID=2 -- Only Premium
--          And IWB.EDWDataEndDate < '01-Nov-2012' And Transaction_Source='DRAGON'
      
						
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


