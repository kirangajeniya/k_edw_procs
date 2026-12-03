-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_allocate_subject_premium_adj


CREATE PROCEDURE dbo.usp_allocate_subject_premium_adj
	@Period VARCHAR(10)
AS 

/*
 *	Name:			dbo.usp_allocate_subject_premium_adj
 *	Author:			Tom Pickrell
 *	Date:			2013-10-30
 *	Description:	
 *	Revision:		
 *
 */

    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_checkpoint BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50) ,
        @vdtPeriodDate AS DATETIME ,
        @vdtLastDateofMonth AS DATETIME ,
        @v_accounting_period VARCHAR(8) ,
        @v_total_layer_prem money ,
        @v_total_layer_prem_dragon money ,
        @v_total_layer_prem_edw money ,
        @v_total_trx_prem money ,
        @v_total_trx_prem_dragon money ,
        @v_total_trx_prem_edw money ,
        @v_adj_ratio1 decimal(38,19) ,
        @v_adj_ratio2 decimal(38,19) ,
        @v_adj_ratio decimal(38,19)
 
    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
				
		IF isdate(@Period) = 0 
		BEGIN
			SET @v_user_message = 'Proc abort - Period date supplied is not a valid date: ' + @Period
			GOTO ENDPROC----do not run the proc
		END
		
		SET @vdtPeriodDate = @Period
		SET @vdtLastDateofMonth = DateAdd(Month, 1, @vdtPeriodDate - Day(@vdtPeriodDate) + 1) -1

		IF @vdtPeriodDate <> @vdtLastDateofMonth
		BEGIN
			SET @v_user_message = 'Proc abort - Period date supplied must be the last date of the month: ' + @Period
			GOTO ENDPROC----do not run the proc
		END
		
		set @v_accounting_period = convert(varchar(4),year(@vdtPeriodDate)) + '/' + case when month(@vdtPeriodDate) < 10 then '0' else '' end + convert(varchar(2),month(@vdtPeriodDate))
		
		/******************************************************************************************************************
		Declare cursor to get the treaties that need to be adjusted
		*******************************************************************************************************************/

		DECLARE @TREATY_ID AS INT ,
		    @TREATY_NAME AS VARCHAR(50) ,
		    @TREATY_TYPE AS VARCHAR(30) ,
		    @LAYER1ADJFACTOR AS decimal(20,19) ,
		    @LAYER2ADJFACTOR AS decimal(20,19) ,
		    @LAYER3ADJFACTOR AS decimal(20,19) ,
		    @LAYER4ADJFACTOR AS decimal(20,19)
            
		DECLARE treaty_cur CURSOR
		FOR
			SELECT TREATY_ID
			      ,TREATY_NAME
			      ,TREATY_TYPE
			      ,LAYER1ADJFACTOR
			      ,LAYER2ADJFACTOR
			      ,LAYER3ADJFACTOR
			      ,LAYER4ADJFACTOR
			  FROM EDW_PREPROD.dbo.LOOKUP_TREATY_TO_ALLOCATE
			  where not (LAYER1ADJFACTOR is null and LAYER2ADJFACTOR is null and LAYER3ADJFACTOR is null and LAYER4ADJFACTOR is null)
			  order by TREATY_TYPE,TREATY_NAME
			  
		OPEN treaty_cur

    ADJUSTLOOP:

		FETCH NEXT FROM treaty_cur INTO @TREATY_ID, @TREATY_NAME, @TREATY_TYPE, 
                                        @LAYER1ADJFACTOR, @LAYER2ADJFACTOR, @LAYER3ADJFACTOR, @LAYER4ADJFACTOR
                                         
		IF @@FETCH_STATUS <> 0 GOTO ADJUSTFINISH
        
		SELECT @v_total_trx_prem_dragon = sum(TRANSACTION_PRM)
			from SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM
			where TREATY_ID = @TREATY_ID
			and DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,ACCOUNTING_PERIOD)+1,0)) = @vdtPeriodDate

		SELECT @v_total_trx_prem_edw = sum(transaction_prm_usd)
			from EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			where treaty_id = @TREATY_ID
			and AccountingPeriod = @v_accounting_period

		SET @v_total_trx_prem = ISNULL(@v_total_trx_prem_dragon,0) + ISNULL(@v_total_trx_prem_edw,0)

		IF @v_total_trx_prem = 0
		BEGIN
			GOTO ADJUSTLOOP
		END
		
    ADJLAYER1SUBJECTPREM:

		IF ISNULL(@LAYER1ADJFACTOR,0) = 0
		BEGIN
			GOTO ADJLAYER2SUBJECTPREM
		END
		
		SELECT @v_total_layer_prem_dragon = SUM(LAYER1_PRM)
			from SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM
			where TREATY_ID = @TREATY_ID
			and DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,ACCOUNTING_PERIOD)+1,0)) = @vdtPeriodDate
			and LAYER1_ADJ_RATIO is null

		SELECT @v_total_layer_prem_edw = SUM(layer1_prm_usd)
			from EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			where treaty_id = @TREATY_ID
			and AccountingPeriod = @v_accounting_period
			and LAYER1_ADJ_RATIO is null

		SET @v_total_layer_prem = ISNULL(@v_total_layer_prem_dragon,0) + ISNULL(@v_total_layer_prem_edw,0)

		IF @v_total_layer_prem = 0
		BEGIN
			GOTO ADJLAYER2SUBJECTPREM
		END
		
		SET @v_adj_ratio1 = cast(@v_total_layer_prem as float) / cast(@v_total_trx_prem as float)
		SET @v_adj_ratio2 = @LAYER1ADJFACTOR / @v_adj_ratio1
		SET @v_adj_ratio = round(@v_adj_ratio2,9)

		UPDATE SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM
			SET LAYER1_ADJ_RATIO = @v_adj_ratio,
			    LAYER1_ADJ_PREM = round(LAYER1_PRM*@v_adj_ratio,2)
			where TREATY_ID = @TREATY_ID
			and DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,ACCOUNTING_PERIOD)+1,0)) = @vdtPeriodDate
			and LAYER1_ADJ_RATIO is null
			
		UPDATE EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			SET layer1_adj_ratio = @v_adj_ratio,
			    layer1_adj_prem_usd = round(layer1_prm_usd*@v_adj_ratio,2)
			where treaty_id = @TREATY_ID
			and AccountingPeriod = @v_accounting_period
			and LAYER1_ADJ_RATIO is null
			
    ADJLAYER2SUBJECTPREM:

		IF ISNULL(@LAYER2ADJFACTOR,0) = 0
		BEGIN
			GOTO ADJLAYER3SUBJECTPREM
		END
		
		SELECT @v_total_layer_prem_dragon = SUM(LAYER2_PRM)
			from SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM
			where TREATY_ID = @TREATY_ID
			and DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,ACCOUNTING_PERIOD)+1,0)) = @vdtPeriodDate
			and LAYER2_ADJ_RATIO is null

		SELECT @v_total_layer_prem_edw = SUM(layer2_prm_usd)
			from EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			where treaty_id = @TREATY_ID
			and AccountingPeriod = @v_accounting_period
			and LAYER2_ADJ_RATIO is null

		SET @v_total_layer_prem = ISNULL(@v_total_layer_prem_dragon,0) + ISNULL(@v_total_layer_prem_edw,0)

		IF @v_total_layer_prem = 0
		BEGIN
			GOTO ADJLAYER3SUBJECTPREM
		END
		
		SET @v_adj_ratio1 = cast(@v_total_layer_prem as float) / cast(@v_total_trx_prem as float)
		SET @v_adj_ratio2 = @LAYER2ADJFACTOR / @v_adj_ratio1
		SET @v_adj_ratio = round(@v_adj_ratio2,9)

		UPDATE SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM
			SET LAYER2_ADJ_RATIO = @v_adj_ratio,
			    LAYER2_ADJ_PREM = round(LAYER2_PRM*@v_adj_ratio,2)
			where TREATY_ID = @TREATY_ID
			and DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,ACCOUNTING_PERIOD)+1,0)) = @vdtPeriodDate
			and LAYER2_ADJ_RATIO is null
			
		UPDATE EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			SET layer2_adj_ratio = @v_adj_ratio,
			    layer2_adj_prem_usd = round(layer2_prm_usd*@v_adj_ratio,2)
			where treaty_id = @TREATY_ID
			and AccountingPeriod = @v_accounting_period
			and LAYER2_ADJ_RATIO is null
			
    ADJLAYER3SUBJECTPREM:

		IF ISNULL(@LAYER3ADJFACTOR,0) = 0
		BEGIN
			GOTO ADJLAYER4SUBJECTPREM
		END
		
		SELECT @v_total_layer_prem_dragon = SUM(LAYER3_PRM)
			from SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM
			where TREATY_ID = @TREATY_ID
			and DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,ACCOUNTING_PERIOD)+1,0)) = @vdtPeriodDate
			and LAYER3_ADJ_RATIO is null

		SELECT @v_total_layer_prem_edw = SUM(layer3_prm_usd)
			from EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			where treaty_id = @TREATY_ID
			and AccountingPeriod = @v_accounting_period
			and LAYER3_ADJ_RATIO is null

		SET @v_total_layer_prem = ISNULL(@v_total_layer_prem_dragon,0) + ISNULL(@v_total_layer_prem_edw,0)

		IF @v_total_layer_prem = 0
		BEGIN
			GOTO ADJLAYER4SUBJECTPREM
		END
		
		SET @v_adj_ratio1 = cast(@v_total_layer_prem as float) / cast(@v_total_trx_prem as float)
		SET @v_adj_ratio2 = @LAYER3ADJFACTOR / @v_adj_ratio1
		SET @v_adj_ratio = round(@v_adj_ratio2,9)

		UPDATE SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM
			SET LAYER3_ADJ_RATIO = @v_adj_ratio,
			    LAYER3_ADJ_PREM = round(LAYER3_PRM*@v_adj_ratio,2)
			where TREATY_ID = @TREATY_ID
			and DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,ACCOUNTING_PERIOD)+1,0)) = @vdtPeriodDate
			and LAYER3_ADJ_RATIO is null
			
		UPDATE EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			SET layer3_adj_ratio = @v_adj_ratio,
			    layer3_adj_prem_usd = round(layer3_prm_usd*@v_adj_ratio,2)
			where treaty_id = @TREATY_ID
			and AccountingPeriod = @v_accounting_period
			and LAYER3_ADJ_RATIO is null
			
    ADJLAYER4SUBJECTPREM:

		IF ISNULL(@LAYER4ADJFACTOR,0) = 0
		BEGIN
			GOTO ADJUSTLOOP
		END
		
		SELECT @v_total_layer_prem_dragon = SUM(LAYER4_PRM)
			from SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM
			where TREATY_ID = @TREATY_ID
			and DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,ACCOUNTING_PERIOD)+1,0)) = @vdtPeriodDate
			and LAYER4_ADJ_RATIO is null

		SELECT @v_total_layer_prem_edw = SUM(layer4_prm_usd)
			from EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			where treaty_id = @TREATY_ID
			and AccountingPeriod = @v_accounting_period
			and LAYER4_ADJ_RATIO is null

		SET @v_total_layer_prem = ISNULL(@v_total_layer_prem_dragon,0) + ISNULL(@v_total_layer_prem_edw,0)

		IF @v_total_layer_prem = 0
		BEGIN
			GOTO ADJUSTLOOP
		END
		
		SET @v_adj_ratio1 = cast(@v_total_layer_prem as float) / cast(@v_total_trx_prem as float)
		SET @v_adj_ratio2 = @LAYER4ADJFACTOR / @v_adj_ratio1
		SET @v_adj_ratio = round(@v_adj_ratio2,9)

		UPDATE SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM
			SET LAYER4_ADJ_RATIO = @v_adj_ratio,
			    LAYER4_ADJ_PREM = round(LAYER4_PRM*@v_adj_ratio,2)
			where TREATY_ID = @TREATY_ID
			and DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,ACCOUNTING_PERIOD)+1,0)) = @vdtPeriodDate
			and LAYER4_ADJ_RATIO is null
			
		UPDATE EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			SET layer4_adj_ratio = @v_adj_ratio,
			    layer4_adj_prem_usd = round(layer4_prm_usd*@v_adj_ratio,2)
			where treaty_id = @TREATY_ID
			and AccountingPeriod = @v_accounting_period
			and LAYER4_ADJ_RATIO is null
			
		GOTO ADJUSTLOOP

    ADJUSTFINISH:

		CLOSE treaty_cur
		DEALLOCATE treaty_cur
           
		SET @v_user_message = 'Adjust allocated subject premium successful !!!'

    ENDPROC:

			/*Gather info for etl_controller*/
			
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
        SELECT @v_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

            /*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id							
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading destination_table_name between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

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
            @status = 0, @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

