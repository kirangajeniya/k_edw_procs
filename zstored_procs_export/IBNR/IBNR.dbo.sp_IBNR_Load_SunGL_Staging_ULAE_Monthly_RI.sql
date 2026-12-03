-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_Load_SunGL_Staging_ULAE_Monthly_RI

-- [sp_IBNR_Load_SunGL_Staging_ULAE_Monthly_RI] '2013008'
CREATE PROC [dbo].[sp_IBNR_Load_SunGL_Staging_ULAE_Monthly_RI]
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
				   ,OrigCurCode
				   ,ULAE_AMT_Orig
				   ,ULAE_AMT_ICP_Orig
				   ,MBU
				   ,L01
				   ,L02
				   ,L03
				   ,L04
				   ,L06
				   ,L07
				   ,L10
				   ,GD1
				   ,GD8
				   ,ReportingOffice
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
		,OrigCurCode
		,SUM(ULAE_AMT_Orig) as ULAE_AMT_ORIG
		,SUM(ULAE_AMT_ICP_VERSION_ORIG) as ULAE_AMT_ICP_VERSION_ORIG
		,MBU
		,L01
		,L02
		,L03
		,L04
		,L06
		,L07
		,L10
		,IIF(GD1='TIRS ADJ','TIRS',GD1) GD1
		,IIF (l01='ASC', 'OTHERS','') AS GD8
		,ReportingOffice
		FROM [IBNR_Monthly_Final_ULAE_RI]
		where [SunPeriod]= @period  
		AND AdhocAllocationFlag=0
		AND NOT ReportingOffice = 'FIRV'
		group by PolicySource, TransactionInsurerCode, AccidentYear,Sun_T1_Code,Sun_T2_Code,Sun_T8_Code, [TransactionASLOB],[TransactionBranchCode],YearOfAccount,[TransactionICP],T9_PropCasualtyFlag,lloydsflag
		,OrigCurCode
		,MBU
		,L01
		,L02
		,L03
		,L04
		,L06
		,L07
		,L10
		,IIF(GD1='TIRS ADJ','TIRS',GD1)
		,ReportingOffice
		,SIGN(ULAE_AMT_Orig)

END
