-- Database: IBNR
-- Schema: dbo
-- Procedure: usp_process_profit_sharing_calc_amounts


CREATE PROCEDURE dbo.usp_process_profit_sharing_calc_amounts
	@Period VARCHAR(10)
AS

	/*****************************************************************************
	**		Name:	usp_process_profit_sharing_calc_amounts
	**		Desc:	Process profit sharing calculations
	**		Tables: IBNR.dbo.DW_PROFIT_SHARING_CALCS
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		04/20/2012	Tom Pickrell	Initial version
	**
	**
	******************************************************************************/


    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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
        @vdtDateLastQuarter AS DATETIME ,
        @v_ProfitSharingAmt money ,
        @v_ProfitSharingPct decimal(10,5) ,
        @v_partial_pct decimal(6,3) ,
        @v_amt_last_quarter money ,
        @v_loss_level int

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
		
		/******************************************************************************************************************
		Get the last date of the previous quarter
		*******************************************************************************************************************/

		SET @vdtDateLastQuarter = DATEADD(qq, DATEDIFF(qq,0,@vdtPeriodDate), 0)-1
		
		/******************************************************************************************************************
		Delete data for period being processed if it already exist
		*******************************************************************************************************************/

		delete from IBNR.dbo.DW_PROFIT_SHARING_CALCS
			where accounting_period = @vdtPeriodDate
			
		/******************************************************************************************************************
		Declare curor to get the base profit sharing calculations for the period being processed
		*******************************************************************************************************************/

		DECLARE @sortid AS INT ,
		    @financial_product_grp AS VARCHAR(50) ,
		    @prog_period AS VARCHAR(50) ,
		    @EARNINGS as money ,
		    @IBNR as decimal(22,9) ,
		    @Losses as money ,
		    @GWP as money ,
		    @min_gwp as money ,
		    @ultimate_loss_ratio decimal(7,3) ,
		    @ultimate_loss_level int ,
		    @ultimate_loss_ratio_min decimal(6,3) ,
		    @ultimate_loss_ratio_max decimal(15,3) ,
		    @profit_participation decimal(6,3) ,
		    @loss_ratio_pct decimal(7,3) ,
		    @profit_sharing_pct decimal(10,5) ,
		    @profit_sharing_amount money
            
		DECLARE calc_cursor CURSOR
		FOR
		        select b.sortid,b.financial_product_grp,b.period,b.EARNINGS,b.IBNR,b.Losses,b.GWP,COALESCE(mingwp.min_gwp,0) as min_gwp,
		               b.UltimateLossRatio,b.ultimate_loss_level,b.ultimate_loss_ratio_min,b.ultimate_loss_ratio_max,b.profit_participation,
		               b.LossRatioPct,cast(Round(b.LossRatioPct*b.profit_participation,5) as decimal(10,5)) as ProfitSharingPct,
		               cast(round((Round(b.LossRatioPct*b.profit_participation,5)*b.EARNINGS)/100,2) as money) as ProfitSharingAmt from
		        (select z.sortid,z.financial_product_grp,z.period,z.EARNINGS,z.IBNR,z.Losses,z.GWP,z.UltimateLossRatio,
		                z.ultimate_loss_level,z.ultimate_loss_ratio_min,z.ultimate_loss_ratio_max,z.profit_participation,
		                cast(case when z.ultimate_loss_level = 1 then
	                             case when z.UltimateLossRatio > z.ultimate_loss_ratio_min then
		                             z.UltimateLossRatio - z.ultimate_loss_ratio_min
		                         else
		                             0 end
		                     else
		                         case when z.UltimateLossRatio < z.ultimate_loss_ratio_min then
		                             z.ultimate_loss_ratio_max - z.ultimate_loss_ratio_min
		                         else
		                             case when z.UltimateLossRatio > z.ultimate_loss_ratio_max then
		                                 0
		                             else    
		                                 z.ultimate_loss_ratio_max - z.UltimateLossRatio
		                             end
		                         end
		                     end as decimal(7,3)) as LossRatioPct from
		        (select pspcts.sortid,a.financial_product_grp,a.period,cast(a.EARNINGS as money) as EARNINGS,a.IBNR,
		                cast(a.Losses as money) as Losses,cast(a.GWP as money) as GWP,
		                cast(case when a.EARNINGS = 0 then 0 else Round(((a.LOSSES+a.IBNR) / a.EARNINGS) * 100,3) end as decimal(7,3)) as UltimateLossRatio,
		                pspcts.ultimate_loss_level,pspcts.ultimate_loss_ratio_min,pspcts.ultimate_loss_ratio_max,pspcts.profit_participation from
		        (select psdet.financial_product_grp,psdet.period,sum(psdet.EARNINGS) as EARNINGS,sum(psdet.IBNR) as IBNR,
		                sum(psdet.Losses) as Losses,sum(psdet.GWP) as GWP
		          from (SELECT financial_product_grp,period,amount as EARNINGS,0 as IBNR,0 as Losses,0 as GWP
		                FROM IBNR.dbo.DW_PROFIT_SHARING_DETAIL
		                WHERE accounting_period = @vdtPeriodDate
		                and category = 'Earnings'
		                union all
		                SELECT financial_product_grp,period,0 as EARNINGS,amount as IBNR,0 as Losses,0 as GWP
		                FROM IBNR.dbo.DW_PROFIT_SHARING_DETAIL
		                WHERE accounting_period = @vdtPeriodDate
		                and category = 'IBNR'
		                union all
		                SELECT financial_product_grp,period,0 as EARNINGS,0 as IBNR,amount as Losses,0 as GWP
		                FROM IBNR.dbo.DW_PROFIT_SHARING_DETAIL
		                WHERE accounting_period = @vdtPeriodDate
		                and category = 'Losses'
		                union all
		                SELECT financial_product_grp,period,0 as EARNINGS,0 as IBNR,0 as Losses,amount as GWP
		                FROM IBNR.dbo.DW_PROFIT_SHARING_DETAIL
		                WHERE accounting_period = @vdtPeriodDate
		                and category = 'GWP') psdet
		         group by psdet.financial_product_grp,psdet.period) a
					inner join IBNR.dbo.DW_PROFIT_SHARING_PROFIT_PCTS pspcts on
						a.financial_product_grp = pspcts.financial_product_grp) z) b
							left outer join IBNR.dbo.DW_PROFIT_SHARING_MIN_GWP mingwp on
								b.financial_product_grp = mingwp.financial_product_grp and
								b.period = mingwp.period
		        order by b.sortid,b.financial_product_grp,right(b.period,2),b.ultimate_loss_level

        OPEN calc_cursor

    CALCLOOP:

        FETCH NEXT FROM calc_cursor INTO @sortid, @financial_product_grp, @prog_period, 
                                         @EARNINGS, @IBNR, @Losses, @GWP, @min_gwp,
                                         @ultimate_loss_ratio, @ultimate_loss_level,
                                         @ultimate_loss_ratio_min, @ultimate_loss_ratio_max,
                                         @profit_participation, @loss_ratio_pct,
                                         @profit_sharing_pct, @profit_sharing_amount
                                         
        IF @@FETCH_STATUS <> 0 GOTO CALCFINISH
        
        SET @v_ProfitSharingAmt = @profit_sharing_amount
        SET @v_ProfitSharingPct = @profit_sharing_pct
        SET @v_partial_pct = 1
        
        if @financial_product_grp = 'MMLTC'
            if @GWP < @min_gwp
                if @GWP <= @min_gwp*.66
					BEGIN
	                    SET @v_ProfitSharingAmt = 0
		                SET @v_ProfitSharingPct = 0
			            SET @v_partial_pct = 0
					END
                ELSE
					BEGIN
                        select @v_partial_pct = partial_profit_part_pct
                            from IBNR.dbo.DW_PROFIT_SHARING_PROFIT_PCTS
                            where FINANCIAL_PRODUCT_GRP = @financial_product_grp
                            and @ultimate_loss_ratio > ultimate_loss_ratio_min
                            and @ultimate_loss_ratio <= ultimate_loss_ratio_max
                        if @@ROWCOUNT = 0 set @v_partial_pct = 0
                        SET @v_ProfitSharingPct = Round(@profit_sharing_pct*@v_partial_pct,5)
                        SET @v_ProfitSharingAmt = Round((@EARNINGS*@v_ProfitSharingPct)/100,2)
					END
        
        if @financial_product_grp = 'SLRR'
            if @GWP < @min_gwp
				BEGIN
					SET @v_ProfitSharingAmt = 0
					SET @v_ProfitSharingPct = 0
					SET @v_partial_pct = 0
				END
        
        if @financial_product_grp in ('PSYCH','PSYCHOLMM','PGU') and @vdtPeriodDate = '3/31/2011'
			BEGIN
				set @v_loss_level = @ultimate_loss_level - 1
			END
        else
			BEGIN
	            set @v_loss_level = @ultimate_loss_level
			END
            
        select @v_amt_last_quarter = profit_sharing_amount
                from IBNR.dbo.DW_PROFIT_SHARING_CALCS
                where accounting_period = @vdtDateLastQuarter
                and financial_product_grp = @financial_product_grp
                and period = @prog_period
                and ultimate_loss_level = @v_loss_level
                
		IF @@ROWCOUNT = 0 set @v_amt_last_quarter = 0
		
        Insert into IBNR.dbo.DW_PROFIT_SHARING_CALCS
        
                (accounting_period
                ,sortid
                ,financial_product_grp
                ,period
                ,earnings
                ,ibnr
                ,losses
                ,gwp
                ,ultimate_loss_ratio
                ,ultimate_loss_level
                ,ultimate_loss_ratio_min
                ,ultimate_loss_ratio_max
                ,profit_participation
                ,loss_ratio_pct
                ,profit_sharing_pct
                ,profit_sharing_amount
                ,profit_sharing_amt_last_qtr
                ,min_gwp
                ,partial_profit_part_pct)
                
        Values (@vdtPeriodDate
               ,@sortid
               ,@financial_product_grp
               ,@prog_period
               ,@EARNINGS
               ,@IBNR
               ,@Losses
               ,@GWP
               ,@ultimate_loss_ratio
               ,@ultimate_loss_level
               ,@ultimate_loss_ratio_min
               ,@ultimate_loss_ratio_max
               ,@profit_participation
               ,@loss_ratio_pct
               ,@v_ProfitSharingPct
               ,@v_ProfitSharingAmt
               ,@v_amt_last_quarter
               ,@min_gwp
               ,@v_partial_pct)

		SET @v_rows_processed = @v_rows_processed + 1
        
        GOTO CALCLOOP

    CALCFINISH:

        CLOSE calc_cursor
        DEALLOCATE calc_cursor
           
        DECLARE @totals_sort_id AS INT ,
            @totals_profit_sharing_amt money
            
		DECLARE totals_cursor CURSOR
		FOR
			select sortid,sum(profit_sharing_amount) as TotalProfitSharing
				from IBNR.dbo.DW_PROFIT_SHARING_CALCS
				where accounting_period = @vdtPeriodDate
				group by sortid
				order by sortid

        OPEN totals_cursor

    TOTALSLOOP:

        FETCH NEXT FROM totals_cursor INTO @totals_sort_id, @totals_profit_sharing_amt
                                         
        IF @@FETCH_STATUS <> 0 GOTO TOTALSFINISH
        
        if @totals_profit_sharing_amt < 0
            update IBNR.dbo.DW_PROFIT_SHARING_CALCS
            set profit_sharing_amount = 0
            where sortid = @totals_sort_id
            and accounting_period = @vdtPeriodDate
            
        GOTO TOTALSLOOP

    TOTALSFINISH:

        CLOSE totals_cursor
        DEALLOCATE totals_cursor
           
		SET @v_user_message = 'Profit sharing calculations sucessful for period ' + @Period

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

