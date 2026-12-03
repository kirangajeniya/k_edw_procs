-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: Get_RD_Report_Claim_Balance_Genius


CREATE PROCEDURE dbo.Get_RD_Report_Claim_Balance_Genius
	@Period VARCHAR(10),@UpdateAllocations CHAR(1)
AS 

-- ================================================================================================
-- Author:		Pankaj Kumar
-- Create date: Apr 21, 2025
-- Description:	Procede RD Monitoring process for Claim out of Balance 
--				called from package PKG_ETL_Procede_Monitor_RD.dtsx
-- ================================================================================================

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
	DECLARE @RD_Monitor_Control_Date DateTime
    BEGIN TRY 

        BEGIN TRANSACTION 

		SELECT @RD_Monitor_Control_Date = RD_Monitor_Control_Date FROM src_procede_db.dbo.RD_Monitor_Control_Date


		    Select  'GENIUS' as Source
				  ,MCE.CLM_MSTR_REF as  Claim_ID
				  ,MPD.INSRD_CD         Claim_Corp
				  ,Case
					When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0  Then 'P'
					When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then 'R'
					END as Tran_Type 
				  ,SUM(	RDC.MVMT_AMT ) as EDWAmount
			From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC -- Join to get monetary transactions
				 on RDC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
			Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE -- Get Claim Information
					on RDC.CLM_SECT_OID = MCE.BE_ID
			Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MT
						on MT.BE_ID=RDC.REPORTING_DAY__OID -- Get Reporting Date
			Left Outer Join  EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2 -- Get Movement Type
						on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
			Left Outer join EDW_PREPROD.dbo.MAP_FGU_AMOUNT fgu -- mas 05/15/2013 
						on fgu.BE_ID = RDC.FGU_AMOUNT_OID and fgu.END_DATE='12/31/9999'
			Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT -- Get Transaction Date
					on MTT.BE_ID=RDC.ENTRY_DATE_DAY__OID
			Where 
			MTT.K2PERIOD_oF_TIME<=
			(
			Select MAX(EDWDataEndDate) EndDate from ETL.Procede.InwardBridge_Control
				Where SourceSystem ='Genius' And BridgeType_ID = 4 And RecordCount <> 0	
			)
			--MTT.K2PERIOD_oF_TIME<?
				and ACT2.END_DATE = '12/31/9999' 
				And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
				And MCE.CLM_MSTR_REF <> '-9999'
				And MCE.CLM_SECT <> '$NOOID'
				And MCE.CLAIM_SOURCE = 'GENIUS'
				And (isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_ORIG,0) <> 0)
				And isNull(fgu.FGU_AMT_CD, '0') <> '1' -- exclude transactions marked as FGU Amounts						
			GROUP BY 
			 MCE.CLM_MSTR_REF 
			,MPD.INSRD_CD
			,Case
				 When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0  Then 'P'
				 When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then 'R'
				END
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
