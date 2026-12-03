-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_Load_SunGL_Staging_ULAE_Monthly_RI_SUN4

CREATE PROC [dbo].[sp_IBNR_Load_SunGL_Staging_ULAE_Monthly_RI_SUN4]
	@Period VARCHAR(10)
AS 
BEGIN


		DELETE FROM [ULAE_Monthly_SunGL_Staging_RI] where [Period]= @period  

		INSERT INTO [dbo].[ULAE_Monthly_SunGL_Staging_RI]
				   ([Period]
				   ,[PolicySource]
				   ,[ULAE_AMT]
				   ,[ULAE_AMT_ICP]
				   ,[LegalEntity]
				   ,[ANAL_T1]
				   ,[ANAL_T2]
				   ,[AccidentYear]
				   ,[ANAL_T8]
				   ,[TransactionASLOB]
				   ,[ANAL_T7]
				   ,[YearOfAccount]
				   ,[TransactionICP]
				   ,[T9_PropCasualtyFlag]
				   ,[lloydsflag]
				   )
 
		SELECT 
		@Period as SunPeriod
		,PolicySource
		,SUM(ULAE_AMT) as ULAE_AMT
		,SUM(ULAE_AMT_ICP_VERSION) as ULAE_AMT_ICP_VERSION
		,TransactionInsurerCode as  LEGAL_ENTITY
		,Sun_T1_Code
		,Sun_T2_Code
		,AccidentYear
		,Sun_T8_Code 
		,[TransactionASLOB]
		,[TransactionBranchCode] as  ANAL_T7
		,YearOfAccount
		,[TransactionICP]
		,T9_PropCasualtyFlag
		,lloydsflag
		FROM [IBNR_Monthly_Final_ULAE_RI_SUN4]
		where [SunPeriod]= @period  
		group by PolicySource, TransactionInsurerCode, AccidentYear,Sun_T1_Code,Sun_T2_Code,Sun_T8_Code, [TransactionASLOB],[TransactionBranchCode],YearOfAccount,[TransactionICP],T9_PropCasualtyFlag,lloydsflag


END
