-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Map_Policy_Direct_Create_Indexes


CREATE PROCEDURE [SSIS].[usp_DRW_Map_Policy_Direct_Create_Indexes]
AS 

	/*****************************************************************************
	**		called from PKG_ETL_DRW_Map_Policy_Direct.dtsx

	**		Proc Name:	SRC_DRW_DB.SSIS.usp_DRW_Map_Policy_Direct_Create_Indexes

	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**
	**		6/21/12	 rmm		changed to template & added more indexes
			6/22/12	 rmm		added sas policy index
			11/27/12 rmm		modify index [idx_map_plcy_assrd_code]
			11/28/12 rmm		adding [idx_procede_att_cov_edw]
			12/12/12 rmm		modify index [idx_map_plcy_assrd_code]
			12/17/12 tap		modify index [idx_map_plcy_assrd_code]
			01/30/13 tap		performance tune
			02/13/13 tap		remove stat creation
			04/22/14 tap		move index rebuild for MAP_POLICY_DIRECT & MAP_POLICY_DIRECT_DRW out of the transaction

			11/13/15 Edwin I	Removed rebuild index on table 	MAP_POLICY_DIRECT_DRW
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

    BEGIN TRY 

        BEGIN TRANSACTION 

			IF  EXISTS (SELECT 1 FROM EDW_PREPROD.sys.indexes WHERE object_id = OBJECT_ID(N'EDW_PREPROD.dbo.MAP_POLICY_DIRECT') AND name = N'idx_map_plcy_plcy_nbr')
				BEGIN
					ALTER INDEX idx_map_plcy_plcy_nbr ON EDW_PREPROD.dbo.MAP_POLICY_DIRECT REBUILD
					WITH (SORT_IN_TEMPDB = ON, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, ONLINE = OFF)
				END
			ELSE
				BEGIN
					CREATE NONCLUSTERED INDEX idx_map_plcy_plcy_nbr ON EDW_PREPROD.dbo.MAP_POLICY_DIRECT (PLCY_NBR)
					INCLUDE (BE_ID,RISK_LOC_ST_NAME,RISK_LOC_ST_CD,ASSMD_DIRECT_NAME,ASSMD_DIRECT_CD,RENEW_BUS,RENEW_BUS_NAME,RENEW_BUS_CD) 
					WITH (MAXDOP = 8, PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, SORT_IN_TEMPDB = ON, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [Indexes]
				END

			IF  NOT EXISTS (SELECT 1 FROM EDW_PREPROD.sys.indexes WHERE object_id = OBJECT_ID(N'EDW_PREPROD.dbo.ATT_ASSRD') AND name = N'idx_procede_att_cov_edw')
			CREATE NONCLUSTERED INDEX idx_procede_att_cov_edw ON edw_preprod.dbo.ATT_ASSRD ([END_DATE], [BE_ID]) INCLUDE ([ASSR_RPII_FLG], [ASSRD_ADDR], [ASSRD_ADDR_1], [ASSRD_ADDR_2], [ASSRD_ADDR_3], [ASSRD_ADDR_4], [ASSRD_ADDR_5], [ASSRD_ADDR_NM], [ASSRD_ANN_REV], [ASSRD_CD], [ASSRD_CTRY], [ASSRD_D_AND_B], [ASSRD_FAX_NBR], [ASSRD_FORTUNE_500], [ASSRD_LEGAL_NM], [ASSRD_MKT_CAP], [ASSRD_NAIC], [ASSRD_NFP_FLG], [ASSRD_PHONE_NBR], [ASSRD_POSTAL_CD], [ASSRD_REG], [ASSRD_ST], [ASSURED_GENERAL_1], [ASSURED_GENERAL_2], [ASSURED_TOTAL_REVENUE], [BE_NAME])  
			WITH (MAXDOP = 8, PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, SORT_IN_TEMPDB = ON, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [Indexes]

			IF  NOT EXISTS (SELECT 1 FROM EDW_PREPROD.sys.indexes WHERE object_id = OBJECT_ID(N'EDW_PREPROD.dbo.ATT_ASSRD') AND name = N'idx_procede_att_assrd')
			CREATE NONCLUSTERED INDEX idx_procede_att_assrd ON EDW_PREPROD.dbo.ATT_ASSRD (END_DATE) INCLUDE (ASSRD_CD, BE_ID) 
			WITH (MAXDOP = 8, PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, SORT_IN_TEMPDB = ON, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [Indexes]

			IF NOT EXISTS(select * from EDW_PREPROD.sys.indexes where name = 'idx_ATT_BRKR_drbrokertype' and object_id = OBJECT_ID(N'EDW_PREPROD.dbo.ATT_BRKR') )
			CREATE NONCLUSTERED INDEX idx_ATT_BRKR_drbrokertype ON EDW_PREPROD.dbo.ATT_BRKR (drbrokertype)
			WITH (PAD_INDEX  = OFF, MAXDOP=8  , SORT_IN_TEMPDB = ON, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON, FILLFACTOR = 100) ON [indexes]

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

