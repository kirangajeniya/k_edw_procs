-- Database: EDW_Staging
-- Schema: tpc
-- Procedure: usp_variance_adjustment



CREATE PROCEDURE tpc.usp_variance_adjustment
(
	@etl_log_id INT,
	@start_time DATETIME,
	@process_period_key INT
)
AS

SET NOCOUNT ON

BEGIN TRAN
BEGIN TRY

	UPDATE tpc.variance_adjustment
	SET		is_current = 0
	WHERE [process_period_key] = @process_period_key
	AND		is_current = 1

	--Aggregate Reconciliation Premium 
	CREATE TABLE #tpc_trial_balance(
		[measure_type_key] [int] ,
		[year_of_account_key] [smallint],
		[distribution_channel_key] [smallint],
		[t2_line_of_business_key] [smallint],
		[t9_property_casualty_split_key] [smallint],
		[measure_value] Numeric(19,4)
	) 
	CREATE CLUSTERED INDEX IDX_C_trial_balance_FKs 
		ON #tpc_trial_balance([measure_type_key] ,
					[year_of_account_key] ,
					[distribution_channel_key] ,
					[t2_line_of_business_key] ,
					[t9_property_casualty_split_key])

	INSERT INTO #tpc_trial_balance
			   ([measure_type_key]
			   ,[year_of_account_key]
			   ,[distribution_channel_key]
			   ,[t2_line_of_business_key]
			   ,[t9_property_casualty_split_key]
			   ,[measure_value])
	SELECT [measure_type_key]
			,[year_of_account_key]
			,[distribution_channel_key]
			,[t2_line_of_business_key]
			,[t9_property_casualty_split_key]
			,SUM([measure_value]) [measure_value]
	  FROM 
		(
			SELECT [measure_type_key]
					,[year_of_account_key]
					,[distribution_channel_key]
					,[t2_line_of_business_key]
					,[t9_property_casualty_split_key]
					,[measure_value]
			FROM [tpc].[fct_eav_trial_balance] tb
			JOIN [tpc].[ledger_account] la ON tb.ledger_account_key = la.ledger_account_key
			WHERE [process_period_key] = @process_period_key
			UNION ALL
			SELECT [measure_type_key]
					,[year_of_account_key]
					,[distribution_channel_key]
					,[t2_line_of_business_key]
					,[t9_property_casualty_split_key]
					,[measure_value]
			FROM [tpc].[fct_eav_trial_balance_adjustment] tb
			JOIN [tpc].[ledger_account] la ON tb.ledger_account_key = la.ledger_account_key
			WHERE [process_period_key] = @process_period_key
		) tb
	GROUP BY [measure_type_key]
			,[year_of_account_key]
			,[distribution_channel_key]
			,[t2_line_of_business_key]
			,[t9_property_casualty_split_key]
			  
	--Aggregate FDV at high grain
	CREATE TABLE #tpc_finance_data_view(
		[measure_type_key] [int],
		[year_of_account_key] [smallint],
		[distribution_channel_key] [smallint],
		[t2_line_of_business_key] [smallint],
		[t9_property_casualty_split_key] [smallint],
		[measure_value] Numeric(19,4)
		)
	CREATE CLUSTERED INDEX IDX_C_finance_data_view_FKs 
		ON #tpc_finance_data_view([measure_type_key] ,
					[year_of_account_key] ,
					[distribution_channel_key] ,
					[t2_line_of_business_key] ,
					[t9_property_casualty_split_key])

	INSERT INTO #tpc_finance_data_view
				([measure_type_key] 
				,[year_of_account_key]
			   ,[distribution_channel_key]
			   ,[t2_line_of_business_key]
			   ,[t9_property_casualty_split_key]
			   ,[measure_value]
			   )
	SELECT [measure_type_key] 
			,[year_of_account_key]
		  ,[distribution_channel_key]
		  ,[t2_line_of_business_key]
		  ,[t9_property_casualty_split_key]
		  ,SUM([measure_value]) [measure_value]
	FROM (
			SELECT fdv.[measure_type_key] 
				,fdv.[year_of_account_key]
				,br.[distribution_channel_key]
				,dyoa.[t2_line_of_business_key]
				,cob.[t9_property_casualty_split_key]
				,fdv.[measure_value]
			FROM tpc.fct_eav_finance_data_view fdv
			JOIN tpc.department_year_of_account dyoa ON dyoa.department_year_of_account_key = fdv.department_year_of_account_key
			JOIN tpc.class_of_business cob ON cob.class_of_business_key = dyoa.class_of_business_key
			JOIN tpc.branch br ON br.branch_key = fdv.branch_key
			WHERE [process_period_key] = @process_period_key
		UNION ALL
			SELECT esia.[measure_type_key] 
				,esia.[year_of_account_key]
				,br.[distribution_channel_key]
				,dyoa.[t2_line_of_business_key]
				,cob.[t9_property_casualty_split_key]
				,esia.[measure_value]
			FROM tpc.fct_eav_event_specific_ibnr_adjustment esia
			JOIN tpc.department_year_of_account dyoa ON dyoa.department_year_of_account_key = esia.department_year_of_account_key
			JOIN tpc.class_of_business cob ON cob.class_of_business_key = dyoa.class_of_business_key
			JOIN tpc.branch br ON br.branch_key = esia.branch_key
			WHERE [process_period_key] = @process_period_key
		UNION ALL
			SELECT bia.[measure_type_key] 
				,bia.[year_of_account_key]
				,bia.[distribution_channel_key]
				,bia.[t2_line_of_business_key]
				,cob.[t9_property_casualty_split_key]
				,bia.[measure_value]
			FROM tpc.fct_eav_bulk_ibnr_adjustment bia
			JOIN tpc.class_of_business cob ON cob.class_of_business_key = bia.class_of_business_key
			WHERE [process_period_key] = @process_period_key
		UNION ALL
			SELECT srp.[measure_type_key] 
				,srp.[year_of_account_key]
				,br.[distribution_channel_key]
				,dyoa.[t2_line_of_business_key]
				,cob.[t9_property_casualty_split_key]
				,srp.[measure_value]
			FROM tpc.fct_eav_settled_reinstatement_premium srp
			JOIN tpc.department_year_of_account dyoa ON dyoa.department_year_of_account_key = srp.department_year_of_account_key
			JOIN tpc.class_of_business cob ON cob.class_of_business_key = dyoa.class_of_business_key
			JOIN tpc.branch br ON br.branch_key = srp.branch_key
			WHERE [process_period_key] = @process_period_key
		UNION ALL
			SELECT xol.[measure_type_key] 
				,xol.[year_of_account_key]
				,xol.[distribution_channel_key]
				,xol.[t2_line_of_business_key]
				,xol.[t9_property_casualty_split_key]
				,xol.[measure_value]
			FROM tpc.fct_eav_excess_of_loss xol
			WHERE [process_period_key] = @process_period_key
		) fct
	GROUP BY 
		  [measure_type_key] 
		  ,[year_of_account_key]
		  ,[distribution_channel_key]
		  ,[t2_line_of_business_key]
		  ,[t9_property_casualty_split_key]

		  
		  
	INSERT INTO tpc.variance_adjustment(
				etl_log_id
				,insert_datetime
				,[measure_type_key] 
				,[process_period_key]
				,[year_of_account_key]
				,[distribution_channel_key]
				,[t2_line_of_business_key]
				,[t9_property_casualty_split_key]
				,[measure_value]
		)
	SELECT	@etl_log_id
			,@start_time
			,ISNULL(fdv.[measure_type_key], tb.[measure_type_key])
			,@process_period_key
			,ISNULL(fdv.[year_of_account_key], tb.[year_of_account_key])
			,ISNULL(fdv.[distribution_channel_key], tb.[distribution_channel_key])
			,ISNULL(fdv.[t2_line_of_business_key], tb.[t2_line_of_business_key])
			,ISNULL(fdv.[t9_property_casualty_split_key], tb.[t9_property_casualty_split_key])
			,ISNULL(tb.[measure_value], 0) - ISNULL(fdv.[measure_value], 0) AS [measure_value]
	FROM		#tpc_trial_balance tb
	FULL JOIN	#tpc_finance_data_view fdv	ON	fdv.[measure_type_key]=tb.[measure_type_key]
				   AND fdv.[year_of_account_key]=tb.[year_of_account_key]
				   AND fdv.[distribution_channel_key]=tb.[distribution_channel_key]
				   AND fdv.[t2_line_of_business_key]=tb.[t2_line_of_business_key]
				   AND fdv.[t9_property_casualty_split_key]=tb.[t9_property_casualty_split_key]
	WHERE ABS(ISNULL(tb.[measure_value], 0) - ISNULL(fdv.[measure_value], 0)) >= 0.01 

	DROP TABLE #tpc_finance_data_view
	DROP TABLE #tpc_trial_balance

	COMMIT TRAN
END TRY
BEGIN CATCH
	ROLLBACK TRAN
	
	DECLARE @intErrorSeverity INT,
			@intErrorState INT,
			@nvcErrorMessage NVARCHAR(4000)
	SELECT	@intErrorSeverity = ERROR_SEVERITY() ,
            @intErrorState = ERROR_STATE(),
            @nvcErrorMessage = ERROR_MESSAGE() 
	RAISERROR (@nvcErrorMessage,
			@intErrorSeverity ,
			@intErrorState 
			)
END CATCH
