-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_RI_Coverage


CREATE PROCEDURE SSIS.usp_DRW_RI_Coverage
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_DRW_RI_Coverage
	**		Desc:	add description here


			07/24/2009 rmotiani
			1/2/13		rmm			template


	**
	**
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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
		
			TRUNCATE TABLE EDW_Staging.dbo.MAP_DRW_COVERAGE_RI

			INSERT INTO EDW_Staging.dbo.MAP_DRW_COVERAGE_RI
			select 
			PolicyCode							= 'DRI_' + replicate('0',6-len(RI.TREATY_ID)) + RI.TREATY_ID + '_' + RI.LAYER_NUM ,
			SectionCode							= 'DRI_' + convert(varchar(20),replicate('0',6-len(RI.TREATY_ID))+RI.TREATY_ID) + replicate('0',2-len(RI.LAYER_NUM))+RI.LAYER_NUM ,
			SectionDetailCode					= 'DRI_' + convert(varchar(20),replicate('0',6-len(RI.TREATY_ID))+RI.TREATY_ID) + replicate('0',2-len(RI.LAYER_NUM))+RI.LAYER_NUM + '001',
			CoverageCode						= 'DRI_' + convert(varchar(20),replicate('0',6-len(RI.TREATY_ID))+RI.TREATY_ID) + replicate('0',2-len(RI.LAYER_NUM))+RI.LAYER_NUM + '001001',
			CoverageEndorsementNumber			= '000',
			CoverageName						= convert(varchar(20),replicate('0',6-len(RI.TREATY_ID))+RI.TREATY_ID) + replicate('0',2-len(RI.LAYER_NUM))+RI.LAYER_NUM + '001001RI', -- AGL or OCC or PREM -- work here
			CoverageCategory					= 'INT',
			CoverageType						= convert(varchar(20),'Reinsurance'), -- work to be done here Aggregate Liability, Occurrence, Premium                                                      
			CoverageEndorsementStartDate		= RI.TREATYEFFDATE,
			CoverageEndorsementEndDate			= RI.TREATYEXPDATE,
			Kalido_TransactionDateTime			= RI.TREATYEFFDATE,
			CoverageOrigCurrency				= 'USD',
			Deductible1Currency					= 'USD',
			Deductible2Currency					= 'USD',
			PremiumRate							= '.0000000',
			Premium								= 0,
			PremiumUSD							= 0,
			ExchangeRate						= '1.00000000',
			RatingBasisAmount					= '0',
			LimitAmount							= convert(varchar(20),'0'), -- if occ or agg then limit else 0
			LimitAmountUSD						= convert(varchar(20),'0'), 
			Deductible1							= 0, -- if occ or agg then PartOf else subpremium
			Deductible1USD						= 0,
			Deductible2							= convert(varchar(20),'0'), -- if occ or agg then Attachment else 0
			Deductible2USD						= convert(varchar(20),'0'),
			COV_FLG_1							= NULL,
			COV_FLG_2							= NULL,
			COV_FLG_3							= NULL,
			COV_NBR_1							= NULL,
			COV_EXT_CD_1						= 'Uncoded',
			COV_EXT_CD_2						= 'Uncoded',
			COV_EXT_DT_1						= '01/01/1900',
			COV_EXT_DT_2						= '01/01/1900',
			COV_EXT_DT_3						= '01/01/1900',
			COV_EXT_DT_4						= '01/01/1900',
			COV_EXT_NBR_1						= NULL,
			COV_EXT_NBR_2						= NULL,
			COV_EXT_NBR_3						= NULL,
			COV_EXT_NBR_4						= NULL,
			COV_EXT_NBR_5						= NULL,
			COV_EXT_NBR_6						= NULL,
			COV_NARTVE							= NULL,
			COV_EXT_REF_1						= NULL,
			COV_EXT_REF_2						= NULL,	
			COV_ProductCode						= CASE WHEN TREATY_TYPE='Facultative' THEN 'RFP' ELSE 'RI' END,
			COV_POLL_CD							= NULL,
			COV_IND_CLASS						= NULL,
			NJ_SURPLUS							= NULL, 
			AUDITABLE							= NULL,
			ADMITTED							= 'Uncoded',
			EXEMPT								= NULL, 
			SUB_PROD_COMM_PCT					= NULL
			from 
				SRC_DRW_DB.dbo.V_EDW_RI_TREATY RI

			TRUNCATE TABLE EDW_Staging.dbo.STG_CBE_Coverage_DRW_RI

			INSERT INTO EDW_Staging.dbo.STG_CBE_Coverage_DRW_RI
			SELECT * FROM EDW_Staging.dbo.MAP_DRW_COVERAGE_RI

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

