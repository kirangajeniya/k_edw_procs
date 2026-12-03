-- Database: EDW_PREPROD
-- Schema: Reporting
-- Procedure: usp_report_FXGainLossReport

 
CREATE PROCEDURE reporting.usp_report_FXGainLossReport
AS
/***************************************************************************************************************************************************
	**		Name:	[reporting].[usp_report_FXGainLossReport]
	**		Desc:	70301 Realised Foreign Exchange Gain/Loss Report with policy and L10 details
	**				
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  -----------------------------------------
	**		2023-12-08	SnGaikwad		    Initial version	
	**
	****************************************************************************************************************************************************/
/* 
EXEC [reporting].[usp_report_FXGainLossReport]
*/
    SET XACT_ABORT ON	
    SET NOCOUNT ON;
	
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
			@vs_object_name VARCHAR(50) ,
			@vdtCloseDate DATETIME , 
			@vsAccountingPeriod VARCHAR(10)

	SET @vn_error  =  0
    SET @vs_process_name  =  OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed  =  0
    SET @vdt_process_start_datetime  =  CURRENT_TIMESTAMP

BEGIN TRY     
				
	/***********************************
	Get current data date
	************************************/
	SELECT @vdt_data_datetime  =  (SELECT sql_date FROM etl.dbo.DAY WHERE today  =  1)

	/***********************************************************
	Get CloseDate for date prior to todays date
	************************************************************/

	SELECT	TOP 1 @vdtCloseDate = Closedate, @vsAccountingPeriod = REPLACE(ReportingMonth, '/', '0')
	FROM	EDW_PREPROD.dbo.LOOKUP_MONTH_END
	WHERE	CloseDate < (SELECT [sql_date] FROM etl.dbo.DAY WHERE today  =  1)
	ORDER	BY CloseDate DESC
 
  	/******************************************************************************************************************
	Determine if it's the close day of the account period. If it's not will do nothing
	*******************************************************************************************************************/

	IF @vdtCloseDate <> @vdt_data_datetime - 1
	BEGIN
		SET @vs_user_message = 'It''s not the close date for ' + @vsAccountingPeriod + ' so Lookup tables of FXGainLossReport will not be updated'
		GOTO ENDPROC----do not run the proc
	END

	/* Create table period */
	DROP TABLE IF EXISTS #period
	CREATE TABLE #period
	(
		period VARCHAR(7)
		,cnt   INT	
	)

	DECLARE @StartValue VARCHAR(7) = @vsAccountingPeriod
	DECLARE @EndValue VARCHAR(7) = @vsAccountingPeriod
	DECLARE @Cnt INT = 1
    
    WHILE @StartValue <= @EndValue
	BEGIN
        INSERT INTO #period (period,cnt) VALUES (@StartValue, @Cnt);
        SET @StartValue = @StartValue + 1
		SET @Cnt = @Cnt + 1
    END

	/* Create tables to store the data all data */
	DROP TABLE IF EXISTS #SubledgerDetailsTest
	CREATE TABLE #SubledgerDetailsTest
	(
		AccountingTreatmentID	INT
		,Period					VARCHAR(7)
		,AccountCode			VARCHAR(10)
		,TransactionDate		INT
		,Amount					DECIMAL(15,3)
		,DebitCredit			VARCHAR(1)
		,ConversionCode			VARCHAR(3)
		,otheramount			DECIMAL(15,3)
		,JournalType			VARCHAR(10)
		,JournalSource			VARCHAR(5)
		,TransactionReference	VARCHAR(100)
		,Description			VARCHAR(27)
		,LegalEntity			VARCHAR(3)
		,L01					CHAR(3)
		,L02					CHAR(3)
		,L03					VARCHAR(7)
		,L04					VARCHAR(9)
		,L05					VARCHAR(8)
		,L06					CHAR(4)
		,L07					VARCHAR(15)
		,L08					VARCHAR(15)
		,L09					VARCHAR(15)
		,L10					VARCHAR(10)
		,DateAdded				DATETIME
		,Sourcesystem			VARCHAR(6)
		,ReportingAmount_3		DECIMAL(15,3)
		,ReportingAmount_4		DECIMAL(15,3)
		,GeneralDesc			VARCHAR(6)
		,AUDIT_NBR				INT	
		,SubjectToPooling		INT
		,SubjectToICP			INT
		,SubjectToICPAssumption	INT
		,AT_RECON_ID			INT
		,GD8					VARCHAR(20)
		,TRANS_REF1				VARCHAR(255)	
		,AllocationNumber		INT
		,Cash_audit_nbr			INT
		,Transdesc				VARCHAR(255)
	)

	/* Create tables to store the data to store ASC Data */
	DROP TABLE IF EXISTS #SubledgerASCtest
	CREATE TABLE #SubledgerASCtest
	(
		AccountingTreatmentID	INT
		,Period					VARCHAR(7)
		,AccountCode			VARCHAR(10)
		,TransactionDate		INT
		,Amount					DECIMAL(15,3)
		,DebitCredit			VARCHAR(1)
		,ConversionCode			VARCHAR(3)
		,otheramount			DECIMAL(15,3)
		,JournalType			VARCHAR(10)
		,JournalSource			VARCHAR(5)
		,TransactionReference	VARCHAR(100)
		,Description			VARCHAR(27)
		,LegalEntity			VARCHAR(3)
		,L01					CHAR(3)
		,L02					CHAR(3)
		,L03					VARCHAR(7)
		,L04					VARCHAR(9)
		,L05					VARCHAR(8)
		,L06					CHAR(4)
		,L07					VARCHAR(15)
		,L08					VARCHAR(15)
		,L09					VARCHAR(15)
		,L10					VARCHAR(10)
		,DateAdded				DATETIME
		,Sourcesystem			VARCHAR(6)
		,ReportingAmount_3		DECIMAL(15,3)
		,ReportingAmount_4		DECIMAL(15,3)
		,GeneralDesc			VARCHAR(6)
		,AUDIT_NBR				INT	
		,SubjectToPooling		INT
		,SubjectToICP			INT
		,SubjectToICPAssumption	INT
		,AT_RECON_ID			INT
		,GD8					VARCHAR(20)
		,TRANS_REF1				VARCHAR(255)	
		,AllocationNumber		INT
		,Cash_audit_nbr			INT
		,Transdesc				VARCHAR(255)
	)

     /* Logic for Initial Load from SP [AT].[usp_getat_Cash_Genius] (Accounting) */ 
	 SET NOCOUNT ON
	 DECLARE @pmx INT
	 DECLARE @getperiod VARCHAR(07)

	 SELECT @pmx = Count(1) FROM #period

	 WHILE @pmx >=1
	 BEGIN
		SELECT @getperiod = period FROM #period WHERE cnt = @pmx	     

		DECLARE @Period VARCHAR(07) = @getperiod  /* '2023009' */

		If  object_id('tempdb..#cash') is not null 
		Drop table #cash

		select  distinct  rs.auditnumber, --LEB_Map.SunGLLegalEntityCode ,
		GAM.SUN_GL_Account accountcode, 
		rs.CLSD_AMT_USD, rs.CLSD_AMT_orig,
		CONVERT(VARCHAR(3), ORGCUR.ORIG_CURR_CD)  OriginalCurrencyCode   
		,Convert(Varchar(4),Year(rs.accounting_period_date)) + Right('00' + Convert(Varchar(2),Month(rs.accounting_period_date)),3) AccountingPeriod
		,Convert(int,(Convert(Varchar(08),rs.accounting_period_date,112))	) as TransactionDate
		 , zse5.E5RXST  as Transaction_type
		 ,LEB_Map.SunGLLegalEntityCode
		into #cash
		 
		FROM edw_preprod.whsusr.rs_direct_account rs --LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TIME MT ON MT.BE_ID = rs.ACCOUNTING_DAY__OID
													 inner JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW mt1 ON mt1.BE_ID = rs.TXN_TYPE_OID
													 LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ACCT_MSTR_EDW ATC ON ATC.BE_ID = RS.ACCT_MSTR_OID
												LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5 	on   CONVERT(VARCHAR(10),zse5.E5TAQV ) = rs.auditnumber  
													 inner join accounting.dbo.Genius_Acc_Map GAM on   GAM.Account_Master_Seq = ATC.ACCT_MSTR_CD COLLATE Latin1_General_CI_AI
													-- LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5 	on   CONVERT(VARCHAR(10),zse5.E5MINB ) = rs.auditnumber 
													 LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR ON ORGCUR.BE_ID = rs.ORIG_ORIG_CURR_OID

		LEFT OUTER JOIN DM_DataStandard.Genius.LegalEntityMapSunGL LEB_Map ON LEB_Map.LegalEntityCode =GAM.Company
																	  AND LEB_MAP.BranchCode = GAM.Branch
		where
		CONVERT(VARCHAR(4), YEAR(rs.accounting_period_date)) + RIGHT('00'+ CONVERT(VARCHAR(2), MONTH(rs.accounting_period_date)),3) =   @Period
		--AND mt1.TXN_TYPE_CD IN ('CSH', 'JNL') 
		and zse5.E5RXST in (1, 2) 
		and TRANSDESC not like '%Year End - Contra%'
		and ATC.ACCT_CD <>'CEDCOM'
		and ATC.ACCT_CD <> 'RILAE'
		and ATC.mnr_ac_type_cd not in ('REV')
		and rs.source_key = 2
		and rs.MBU = 'ASC'
		--  and LEB_Map.SunGLLegalEntityCode not in ('AHO', 'ASG')
		-- and rs.Auditnumber ='3148544'

		--SELECT * FROM #cash 
		If  object_id('tempdb..#cash_9201') is not null 
		Drop table #cash_9201

		select  rank() over (order by Auditnumber) cnt, * into #cash_9201 from #cash where accountcode = '9201'

		-- select * from #cash_9201

		If  object_id('tempdb..#cash_1') is not null 
		Drop table #cash_1

		select  Auditnumber as src_Auditnumber, *  into #cash_1   from #cash 

		delete from #cash_1

		------ process 9201  data -----
		-- select * from #cash_1

		declare @n int
		declare @max_n int

		declare @auditnumber varchar(10)
		declare @LE varchar(10)
		declare @accountcode varchar(10)
		declare @accountingperiod varchar(10)
		declare @transactiondate varchar(10)
		declare @alloc_nbr varchar (10)
		declare @alloc_nbr_1 varchar (10)
		declare @alloc_method varchar(3) 
		declare @amt decimal(15,3)

		set @n = 1
		set @max_n = (select count(*) from #cash_9201)

		while @n <=@max_n
		begin 
				select	@auditnumber = auditnumber,
						@LE = SunGLlegalEntityCode,
						@accountcode= accountcode,
						@accountingperiod = accountingperiod,
						@transactiondate = transactiondate,
						@amt = CLSD_AMT_USD
				From	#cash_9201
				where	cnt = @n

				select @alloc_nbr = zse5.E5OANB, @alloc_method =   zse5.E5E0F8   from SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5 
				where zse5.E5TAQV  =@auditnumber -- zse5.E5MINB =@auditnumber
				
				--zse5.E5TAQV  =@auditnumber -- and zse5.E5E0F8 ='3'  changed to E5MINB based on Ajay kumar input during 201805 ME issue

				-- select @auditnumber, @alloc_nbr , @alloc_method 

				If @alloc_method = '3'
					Begin
					    
						SELECT @alloc_nbr_1 =  BUOOCD FROM SRC_GENIUS_DB.dbo.ZSBUDF00_AllocationSession WHERE BURVAC =@alloc_nbr
						IF (SELECT SUM( M4E5AB) FROM SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5  INNER JOIN SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 ON zsm4.M4MINB = zse5.E5MINB
						--changed to E5MINB based on Ajay kumar input during 201805 ME issue
								WHERE zsm4.M4OOCD = @alloc_nbr_1 AND zse5.E5TRRF  NOT IN( 'CSH', 'JNL')) <>0.00

							Begin
							--SELECT * FROM #cash_1 
								Insert into #cash_1 
								select  @auditnumber ,   zse5.E5TAQV, -- zsm4.M4MINB,
								@accountcode,  M4E5AB*-1, 0, --M4E5AB*-1/E5TARN,
								E5M1CD -- M4OSCD
								, @accountingperiod,@transactiondate, zse5.E5RXST,@LE --, E5TRRF, E5E0F8,E5TARN, M4E5AB,E5E5AB, M4OSCD,*
								from SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5  inner join SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 on zsm4.M4MINB =  zse5.E5MINB  --changed to E5MINB based on Ajay kumar input during 201805 ME issue
								where zsm4.M4OOCD = @alloc_nbr_1 and zse5.E5TRRF  not in( 'CSH', 'JNL') and M4E5AB <>0.00

							End 
						ELSE
							BEGIN

								INSERT INTO #cash_1 
								SELECT TOP 1  @auditnumber ,   zse5.E5TAQV, --zsm4.M4MINB,
								@accountcode,  @amt, 0, -- @amt/E5TARN, 
								E5M1CD --M4OSCD
								, @accountingperiod,@transactiondate ,zse5.E5RXST ,@LE-- E5RXST , E5TRRF, E5E0F8,E5TARN, M4E5AB,E5E5AB, M4OSCD,*
								FROM SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5  INNER JOIN SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 ON zsm4.M4MINB = zse5.E5MINB  --changed to E5MINB based on Ajay kumar input during 201805 ME issue
								WHERE zsm4.M4OOCD = @alloc_nbr_1 -- and zse5.E5TRRF  not in( 'CSH', 'JNL')
								ORDER BY zsm4.M4MINB

							END

					END
				ELSE  
					BEGIN
						IF 	(SELECT SUM( M4E5AB) FROM SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5  INNER JOIN SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 ON zsm4.M4MINB = zse5.E5MINB  --changed to E5MINB based on Ajay kumar input during 201805 ME issue
							WHERE zsm4.M4OOCD = @alloc_nbr AND zse5.E5TRRF  NOT IN( 'CSH', 'JNL')) <>0

							Begin
									Insert into #cash_1 
									select   @auditnumber ,  zse5.E5TAQV, -- zsm4.M4MINB,
									@accountcode,  M4E5AB, 0, --M4E5AB/E5TARN, 
									E5M1CD -- M4OSCD
									, @accountingperiod,@transactiondate,zse5.E5RXST ,@LE-- E5RXST , E5TRRF, E5E0F8,E5TARN, M4E5AB,E5E5AB, M4OSCD,*
									from SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5  inner join SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 on zsm4.M4MINB =zse5.E5MINB  --changed to E5MINB based on Ajay kumar input during 201805 ME issue
									where zsm4.M4OOCD = @alloc_nbr and zse5.E5TRRF  not in( 'CSH', 'JNL') and zsm4.M4MINB <>0
							End

						ELSE
							BEGIN
									INSERT INTO #cash_1 
									SELECT TOP 1  @auditnumber ,   zse5.E5TAQV, -- zsm4.M4MINB,
									@accountcode,  @amt, 0, -- @amt/E5TARN, 
									E5M1CD -- M4OSCD
									, @accountingperiod,@transactiondate,zse5.E5RXST ,@LE -- E5RXST , E5TRRF, E5E0F8,E5TARN, M4E5AB,E5E5AB, M4OSCD,*
									FROM SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5  INNER JOIN SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 ON zsm4.M4MINB = zse5.E5MINB  --changed to E5MINB based on Ajay kumar input during 201805 ME issue
									WHERE zsm4.M4OOCD = @alloc_nbr  
									ORDER BY zsm4.M4MINB
							END
					END 

				
				SET @n = @n +1

		END
		---------------------------------------------------
		 ------ process 2111 data -----	 
		 
		 set @transactiondate = Left(@Period,4) +   right(@Period ,2) +'01'
		 
		 If  object_id('tempdb..#cash_2111') is not null 
		 Drop table #cash_2111

		 select  rank() over (order by Auditnumber) cnt, * into #cash_2111 from #cash where  accountcode in ('4311','2111')
		 -- select * from #cash_2111
		   
		  Insert into #cash_1 ( auditnumber,  SunGLLegalEntityCode,  Accountcode, CLSD_AMT_USD, CLSD_AMT_orig, OriginalCurrencyCode, AccountingPeriod , TransactionDate)
		  select auditnumber, SunGLLegalEntityCode,  Accountcode,CLSD_AMT_USD,CLSD_AMT_orig,OriginalCurrencyCode, @Period,transactiondate 
		  From  #cash_2111
		  where Transaction_type in (1,2) -- and accountcode ='2111'


		 declare @alloc_nbr_2 varchar (10)


		  If  object_id('tempdb..#auditnumber_tbl') is not null 
		  Drop table #auditnumber_tbl

		  -- select * from #auditnumber_tbl 
		  create table #auditnumber_tbl  
		 ( id int identity(1,1),
		   auditnumber varchar(10),
		   Legalentity varchar(10),
		  -- journal_type Varchar(10)
		  Sun_GL_accountcode VARCHAR(10)
		   )

		 If  object_id('tempdb..#auditnumber_tbl_4311') is not null 
		 Drop table #auditnumber_tbl_4311

		 create table #auditnumber_tbl_4311  
		 ( id int identity(1,1),
		   auditnumber varchar(10),
		   Legalentity varchar(10),
		  -- journal_type Varchar(10)
		  Sun_GL_accountcode VARCHAR(10)
		  )


			insert into #auditnumber_tbl (auditnumber ,Legalentity ,Sun_GL_accountcode )

			select distinct  --zsm4.M4MINB ,  
			zse5.E5TAQV,  LEB_Map.SunGLLegalEntityCode,
			--E5TRRF --,* 
			SUN_GL_Account
			from  SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5  inner join SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 on zsm4.M4MINB = zse5.E5MINB  --changed to E5MINB based on Ajay kumar input during 201805 ME issue
			inner join SRC_GENIUS_DB.dbo.ZSBUDF00_AllocationSession zsbu on zsm4.M4OOCD = zsbu.BUOOCD
			left outer join accounting.dbo.Genius_Acc_Map GAM on   GAM.Account_Master_Seq = zse5.E5MPNB
			LEFT OUTER JOIN DM_DataStandard.Genius.LegalEntityMapSunGL LEB_Map ON LEB_Map.LegalEntityCode =GAM.Company
																		AND LEB_MAP.BranchCode = GAM.Branch
			where substring (cast(zsbu.BUSQTX as varchar(8)), 2, 4)   =  substring(@Period , 3, 2) + right(@Period  , 2)   
			AND zse5.E5TARI IN (1, 2, 3)
			and  GAM.SUN_GL_Account in ('2111'  )
		--	and LEB_Map.SunGLLegalEntityCode not in ('AHO', 'ASG')

			insert into #auditnumber_tbl_4311 (auditnumber ,Legalentity ,Sun_GL_accountcode )

			 select distinct  --zsm4.M4MINB , 
			 zse5.E5TAQV, LEB_Map.SunGLLegalEntityCode, 
			 isnull(GAM.SUN_GL_Account, '4311') 
		 
			from SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 left outer join  SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5  on zsm4.M4MINB = zse5.E5MINB  --changed to E5MINB based on Ajay kumar input during 201805 ME issue
			inner join SRC_GENIUS_DB.dbo.ZSBUDF00_AllocationSession zsbu on zsm4.M4OOCD = zsbu.BUOOCD
			left outer join accounting.dbo.Genius_Acc_Map GAM on   GAM.Account_Master_Seq = zsbu.BUMPNB
			LEFT OUTER JOIN DM_DataStandard.Genius.LegalEntityMapSunGL LEB_Map ON LEB_Map.LegalEntityCode = ISNULL( GAM.Company, M4CNCD) -- GAM.Company
																		AND LEB_MAP.BranchCode =  ISNULL( GAM.Branch, LEB_MAP.BranchCode ) -- GAM.Branch
			where substring (cast(zsbu.BUSQTX as varchar(8)), 2, 4)   =  substring(@Period , 3, 2) + right(@Period, 2)   
			AND zse5.E5TARI IN (1, 2, 3)
			and isnull(GAM.SUN_GL_Account, '4311') in ( '4311' )  
		--    and LEB_Map.SunGLLegalEntityCode not in ('AHO', 'ASG')


		  declare @i int
		  declare @max_i int
		  declare @amount decimal(20,3) 
		  declare @otheramt decimal(20,3)
		  declare @amount_next decimal(20,3) 
		  declare @otheramt_next decimal(20,3)
		  DECLARE @Currency_code varchar(3) 
		  Declare @AuditAllocSeq INT

		  DECLARE @Sun_GL_accountcode VARCHAR(10)
		  
		  Declare @journal_type varchar(10)
		  DECLARE @JournalSource VARCHAR(5)
		  DECLARE @TransactionReference VARCHAR(100)

		  set @i =1
		  set @max_i =( select max(id) from #auditnumber_tbl)
		  
		 while @i <= @max_i
		  begin
		 
		   select @alloc_nbr_2 = auditnumber ,
				  @Sun_GL_accountcode = Sun_GL_accountcode,
				  @LE = Legalentity
				--  @journal_type = journal_type
		   from #auditnumber_tbl where id = @i
		 
		 set  @amount  =0
		 set @otheramt  = 0

    			select top 1  @amount =  M4B309
							 ,@otheramt = M4B308
							 ,@Currency_code = ISNULL(FX.ISOCode, E5M1CD)  -- M4OSCD
		 
				from   SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4  inner join SRC_GENIUS_DB.dbo.ZSBUDF00_AllocationSession zsbu on zsm4.M4OOCD = zsbu.BUOOCD
				inner join SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5   on zsm4.M4MINB = zse5.E5MINB  --changed to E5MINB based on Ajay kumar input during 201805 ME issue
				LEFT OUTER JOIN  [EDW_PREPROD].[dbo].[LOOKUP_ISO_CURRENCYRATES] FX ON zse5.E5M1CD = FX.CurrencyCode COLLATE Latin1_General_CI_AI AND REPLACE(FX.JoinMonth , '/','0') = @Period
				where zse5.E5TAQV = @alloc_nbr_2  -- zsm4.M4MINB
				and   substring (cast(zsbu.BUSQTX as varchar(8)), 2, 4)   =  substring(@Period, 3, 2) + right(@Period, 2)  
				order by M4MQNB

				select  @AuditAllocSeq = Max(M4MQNB) + 1
				from  SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 inner join SRC_GENIUS_DB.dbo.ZSBUDF00_AllocationSession zsbu on zsm4.M4OOCD = zsbu.BUOOCD
				inner join SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5   on zsm4.M4MINB = zse5.E5MINB --E5TAQV  MP    -- New join added
				where zse5.E5TAQV = @alloc_nbr_2    -- Old value zsm4.M4MINB
				and   substring (cast(zsbu.BUSQTX as varchar(8)), 2, 4)   =  substring(@Period, 3, 2) + right(@Period, 2)  
				
				set @amount_next = 0
				set @otheramt_next = 0

				select        @amount_next =  M4B309
							 ,@otheramt_next = M4B308
							 --,@Currency_code = M4OSCD
		 
				from   SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4  --inner join SRC_GENIUS_DB.dbo.ZSBUDF00_AllocationSession zsbu on zsm4.M4OOCD = zsbu.BUOOCD
				inner join SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5   on zsm4.M4MINB = zse5.E5MINB --E5TAQV  MP    -- New join added
				where zse5.E5TAQV =   @alloc_nbr_2   --zsm4.M4MINB
				and   M4MQNB =  @AuditAllocSeq

				IF @amount_next is null   set @amount_next = 0
				IF @otheramt_next is null set @otheramt_next = 0
				
				select @amount = (@amount -@amount_next) *-1 , @otheramt = (@otheramt - @otheramt_next) *-1

		    IF @amount  !=0
			BEGIN
				Insert into #cash_1 ( auditnumber, SunGLLegalEntityCode, Accountcode, CLSD_AMT_USD, CLSD_AMT_orig, OriginalCurrencyCode, AccountingPeriod , TransactionDate)
				select  @alloc_nbr_2, @LE, @Sun_GL_accountcode, @Amount, @otheramt, @Currency_code, @Period, @transactiondate
			END			 

			-- select *      from #cash_1  select   * from #cash_2111 where auditnumber ='3164608'

			SET @i = @i +1 
			 
		  END

		 -------------------------
		 -- Process 4311 transaction

		  declare @x int
		  declare @max_x int

		   set @x =1
		  set @max_x =( select max(id) from #auditnumber_tbl_4311)
		  
		 while @x <= @max_x
		  begin
		 
		   select @alloc_nbr_2 = auditnumber ,
				  @Sun_GL_accountcode = Sun_GL_accountcode,
				  @LE = Legalentity
				--  @journal_type = journal_type
		   from #auditnumber_tbl_4311 where id = @x
		 
		 set @amount =0
		 set @otheramt = 0
		 
    			select top 1  @amount =  M4B309
							 ,@otheramt = M4B308
							 ,@Currency_code =  ISNULL(FX.ISOCode, ISNULL(E5M1CD , M4OSCD))
		 
				from   SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4  inner join SRC_GENIUS_DB.dbo.ZSBUDF00_AllocationSession zsbu on zsm4.M4OOCD = zsbu.BUOOCD
				left outer join SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5   on zsm4.M4MINB = zse5.E5MINB  --changed to E5MINB based on Ajay kumar input during 201805 ME issue
				LEFT OUTER JOIN  [EDW_PREPROD].[dbo].[LOOKUP_ISO_CURRENCYRATES] FX ON ISNULL(E5M1CD , M4OSCD) = FX.CurrencyCode COLLATE Latin1_General_CI_AI AND REPLACE(FX.JoinMonth , '/','0') = @Period
				where zse5.E5TAQV = @alloc_nbr_2   -- earlier zsm4.M4MINB MP
				and   substring (cast(zsbu.BUSQTX as varchar(8)), 2, 4)   =  substring(@Period, 3, 2) + right(@Period, 2)  
				order by M4MQNB

				select  @AuditAllocSeq = Max(M4MQNB) + 1
				from  SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 left outer join SRC_GENIUS_DB.dbo.ZSBUDF00_AllocationSession zsbu on zsm4.M4OOCD = zsbu.BUOOCD
				inner join SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5   on zsm4.M4MINB = zse5.E5MINB --  New join added E5TAQV
				where zse5.E5TAQV = @alloc_nbr_2   --  old join zsm4.M4MINB = @alloc_nbr_2  MP
				and   substring (cast(zsbu.BUSQTX as varchar(8)), 2, 4)   =  substring(@Period, 3, 2) + right(@Period, 2)  
				
				set @amount_next = 0
				set @otheramt_next = 0

				select        @amount_next =  M4B309
							 ,@otheramt_next = M4B308
							 --,@Currency_code = M4OSCD
		 
				from   SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4  --inner join SRC_GENIUS_DB.dbo.ZSBUDF00_AllocationSession zsbu on zsm4.M4OOCD = zsbu.BUOOCD
				inner join SRC_GENIUS_DB.dbo.ZSBUDF00_AllocationSession zsbu on zsm4.M4OOCD = zsbu.BUOOCD -- Added this to test Line
				inner join SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5   on zsm4.M4MINB = zse5.E5MINB --E5TAQV
				where zse5.E5TAQV = @alloc_nbr_2   --  old join zsm4.M4MINB =   @alloc_nbr_2
				and   M4MQNB =  @AuditAllocSeq
				and   substring (cast(zsbu.BUSQTX as varchar(8)), 2, 4)   =  substring(@Period, 3, 2) + right(@Period, 2)  -- -- Added this to test Line

				IF @amount_next is null   set @amount_next = 0
				IF @otheramt_next is null set @otheramt_next = 0
				
				select @amount = (@amount -@amount_next) *-1 , @otheramt = (@otheramt - @otheramt_next) *-1
		    IF @amount  !=0
			BEGIN		    
				Insert into #cash_1 ( auditnumber, SunGLLegalEntityCode, Accountcode, CLSD_AMT_USD, CLSD_AMT_orig, OriginalCurrencyCode, AccountingPeriod , TransactionDate)
				select  @alloc_nbr_2, @LE, @Sun_GL_accountcode, @Amount, @otheramt, @Currency_code, @Period, @transactiondate
			END			 

			-- select *      from #cash_1  select   * from #cash_2111 where auditnumber ='3164608'

			SET @x = @x +1 
			 
		  END
		 --------------------------

		Update C
		set C.Originalcurrencycode = ISOCode
		--select C.Originalcurrencycode , ISOCode
		From  #Cash_1 C inner join (select distinct CurrencyCode, ISOCode  from [EDW_PREPROD].[dbo].[LOOKUP_ISO_CURRENCYRATES] ) FX on c.OriginalCurrencyCode = FX.CurrencyCode  
		WHERE c.accountcode = '9201'

		declare @AccountingTreatmentID INT		

		select @AccountingTreatmentID = at.accountingTreatmentID ,
			   @journal_type =   ac.JournalType ,
			   @JournalSource =  ac.JournalSource ,
			   @TransactionReference = ac.TransactionReference

		FROM accounting.at.AccountingTreatment at INNER JOIN Accounting.at.AccountingTreatmentCustomizations  ac ON at.AccountingTreatmentID = ac.AccountingTreatmentID
		WHERE treatment = 'Genius CASH Data'

		If  object_id('tempdb..#Cash_final') is not null 
		Drop table #Cash_final

		SELECT @AccountingTreatmentID AS AccountingTreatmentID
			, AccountingPeriod 
			, accountcode
			, TransactionDate
			, CAST( CLSD_AMT_USD AS DECIMAL(15,3)) Amount
			, CASE WHEN CLSD_AMT_USD > 0 THEN 'D' ELSE 'C' END DebitCredit,
			OriginalCurrencyCode,
			CAST( CLSD_AMT_orig AS DECIMAL(15,3)) otheramount,
			@journal_type JournalType,
			@JournalSource JournalSource,
			@TransactionReference TransactionReference,

			'ACCOUNT RECEIVABLE - GENIUS' Description ,
		 
		 GETDATE() dateadded,
		'Genius'  Sourcesystem,
		 'GENIUS'  GD 
		 ,auditnumber
		 ,SunGLLegalEntityCode
		INTO #Cash_final
		FROM  #Cash
		WHERE accountcode NOT IN ( '9201', '2111', '4311') AND CLSD_AMT_USD <>0
	 
		UNION ALL


		SELECT @AccountingTreatmentID , AccountingPeriod , accountcode, TransactionDate,   CAST( CLSD_AMT_USD AS DECIMAL(15,3)), 
			   CASE WHEN CLSD_AMT_USD > 0 THEN 'D' ELSE 'C' END,
			OriginalCurrencyCode,
			CAST( CLSD_AMT_orig AS DECIMAL(15,3)),
			@journal_type JournalType,
			@JournalSource JournalSource,
			@TransactionReference TransactionReference,

			'ACCOUNT RECEIVABLE - GENIUS' Description ,
		 
			GETDATE() dateadded,
			'Genius'  Sourcesystem,
			'GENIUS'  GD 
			,auditnumber
			,SunGLLegalEntityCode
		FROM  #Cash_1
		WHERE CLSD_AMT_USD <>0			 
		
		/*Truncate table #SubledgerDetailsTest*/
		INSERT INTO #SubledgerDetailsTest				 
		SELECT 
						 @AccountingTreatmentID [AccountingTreatmentID] 
						,@Period [Period]
						,ISNULL(m.Sun6_accountcode,C.Accountcode) AS [AccountCode] 
						,ISNULL(C.TransactionDate, CONVERT(INT,(CONVERT(VARCHAR(08), RDA.accounting_period_date,112))))  [TransactionDate] 
						,C.Amount [Amount]
						,C.DebitCredit  [DebitCredit] 
						,C.OriginalCurrencyCode  [ConversionCode] 
						,C.otheramount
						,C.JournalType
						,C.JournalSource
						,C.TransactionReference
						,C.Description
						,ISNULL(RDA.MBU, LE_V4.MBU_CODE) AS LegalEntity
						,ISNULL(ISNULL(RDA.L01,  LE_V4.L01_ENTITY), '') AS L01
						,ISNULL(RDA.L02, '')    AS L02
						,ISNULL(RDA.L03, '')	 AS L03
						,ISNULL(RDA.L04, '')	 AS L04
						,ISNULL( RDA.L05, '')	 AS L05
						,ISNULL( RDA.L06, '')	 AS L06
						,ISNULL(RDA.L07, '')	 AS L07
						,ISNULL(RDA.L08, '')	 AS L08
						,ISNULL(RDA.L09, '')	 AS L09
						,ISNULL( RDA.L10, '')	 AS L10
						,GETDATE() AS [DateAdded]
						,C.Sourcesystem   
						,CAST( CASE WHEN fx1.ExChangeRate IS NULL THEN NULL ELSE C.Amount/fx1.ExChangeRate END  AS DECIMAL(15,3)) AS [ReportingAmount_3]
						,CAST( CASE WHEN fx2.ExChangeRate IS NULL THEN NULL ELSE C.Amount/fx2.ExChangeRate END  AS DECIMAL(15,3)) AS [ReportingAmount_4]
						,C.GD AS  [GeneralDesc]
						,ISNULL(C.auditnumber,0)  AS [AUDIT_NBR]
						,0 AS SubjectToPooling
						,0	AS SubjectToICP
						,0	AS SubjectToICPAssumption
						,0	AS AT_RECON_ID
						-- , Round( case when cast(fx1.ExChangeRate as decimal(15,3)) is null then Null else C.Amount/fx1.ExChangeRate End , 2) as Value3,
						-- Round( case when cast(fx2.ExChangeRate as decimal(15,3)) is null then Null else C.Amount/fx2.ExChangeRate End  , 2) as Value4
						,GD8
						,RDA.TRANS_REF1
						--,ISNULL(NULLIF(RDA.TRANS_REF1,''), RDA.TRANS_REF2) AS TRANS_REF2
						,NULL AllocationNumber
						,CASE WHEN accountcode LIKE '10%' THEN C.auditnumber+1 ELSE 0 END  AS  Cash_audit_nbr
						,rda.Transdesc AS Transdesc
		FROM			#Cash_final c 
		LEFT OUTER JOIN edw_preprod.WHSUSR.RS_DIRECT_ACCOUNT  RDA ON C.auditnumber = RDA.auditnumber
		LEFT OUTER JOIN [Accounting].[dbo].[Genius_Cash_Account_Maping] m ON c.accountcode = m.Sun4_accountcode AND ISNULL(m.L01, '') = IIF(m.L01 IS NULL, '', RDA.L01) COLLATE Latin1_General_CI_AI
		LEFT OUTER JOIN [Accounting].[dbo].[MBU_LegalEntity_Map_V6] LE_V4 ON C.SunGLLegalEntityCode = LE_V4.V4_LEGAL_ENTITY 
		LEFT OUTER JOIN [EDW_PREPROD].[dbo].[LOOKUP_ISO_CURRENCYRATES] fx1 ON fx1.ISOCode =RDA.RPTCURR1_CD AND REPLACE(fx1.JoinMonth, '/' ,'0')   =   @Period
		LEFT OUTER JOIN	[EDW_PREPROD].[dbo].[LOOKUP_ISO_CURRENCYRATES] fx2 ON fx2.ISOCode =RDA.RPTCURR2_CD AND REPLACE(fx2.JoinMonth, '/' ,'0')   =   @Period
     SET @pmx = @pmx - 1
     END

    --WHERE ISNULL(RDA.L01,'') NOT IN ('AHO', 'ASG')

	/* Logic to get allocation numbers */	
	INSERT INTO	#SubledgerASCtest 
	SELECT	* 
	FROM	#SubledgerDetailsTest 
	WHERE	Legalentity = 'ASC'	
			
	UPDATE		sl
	SET			sl.allocationnumber = alloc.AllocationNumber
	FROM		#SubledgerASCtest  sl
	JOIN		EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT_alloc alloc(nolock) 
	ON			alloc.AuditNumber = sl.AUDIT_NBR --COLLATE DATABASE_DEFAULT  
	AND			alloc.source_key =2
				
	--bank transactions
	UPDATE  sl
	SET		sl.allocationnumber = sl1.AllocationNumber
	FROM	#SubledgerASCtest  sl
	JOIN	#SubledgerASCtest  sl1 (nolock) 
	ON		sl1.AUDIT_NBR = sl.AUDIT_NBR --COLLATE DATABASE_DEFAULT   
	AND		sl1.allocationnumber<>0
	WHERE	sl.allocationnumber = 0
				
	UPDATE  sl
	SET		sl.allocationnumber = sl1.AllocationNumber
	FROM	#SubledgerASCtest  sl
	JOIN	#SubledgerASCtest    sl1(nolock) 
	ON		sl1.AUDIT_NBR = sl.Cash_audit_nbr  
	AND		sl1.allocationnumber<>0
	WHERE	sl.allocationnumber = 0
	AND		sl.Cash_audit_nbr <>0

	/* SIF OIF update logic from SP usp_UpdateIBNRData (Accounting) */	
	DECLARE @ipmx INT
	DECLARE @igetperiod VARCHAR(07)

	SELECT @ipmx = Count(1) FROM #period

	WHILE @ipmx >=1
	BEGIN
		SELECT @igetperiod = period FROM #period where cnt = @ipmx	     

		DECLARE @iPeriod VARCHAR(07) = @igetperiod
		
		UPDATE s
		SET s.L10 = case when AccountCode in ('10701','10703','10704','10705','10706','10707','10708','10709','10710','10717','10718','10719','10720')  
		                                         Then 'OIFZZZ'
		                           when s.AccountCode in ('10702','10704','10711','10712','10713','10714','10715')  
		                                         Then 'SIFZZZ'
		
		                           end
		
		FROM #SubledgerASCtest S
		 
			INNER JOIN (SELECT DISTINCT AccountingTreatmentID,Frequency FROM Accounting.at.AccountingTreatmentCustomizations) a
			ON a.AccountingTreatmentID = s.AccountingTreatmentID
			WHERE s.Period= @iPeriod -- @Period 
			--AND (NULLIF(LTRIM(RTRIM(@SourceSystem)),'') IS NULL OR s.SourceSystem IN (CASE WHEN @SourceSystem = 'DRAGON' THEN 'IVOS' END,CASE WHEN @SourceSystem <> 'DRAGON' THEN @SourceSystem ELSE @SourceSystem END))
			AND s.SourceSystem = 'Genius'
			AND a.Frequency = 2 
		AND 
		s.AccountCode in ('10701','10702','10703','10704','10705','10706','10707','10708','10709','10710',
		                            '10711','10712','10713','10714','10715','10716','10717','10718','10719','10720'
		                           )
		AND s.LegalEntity ='ASC'
		AND s.Period = @iPeriod 


	/* Fx Logic from SP usp_UpdateIBNRData (Accounting) */
	----- Update IBNR data and Swap the Amounts  for Singapore/HK/AOZ 

	UPDATE SUB
	   SET SUB.ReportingAmount_3 = SUB.Amount , SUB.Amount =
	       CASE WHEN SUB.SourceSystem IN ('FIRSTGEN','PREMIUM') THEN  SUB.ReportingAmount_3 ELSE   CAST((CAST(IIF(SUB.ConversionCode = 'USD', 1, RTOCUSD.ExchangeRate)
	                               * (1 / NULLIF(RT1.ExchangeRate, 0)) AS FLOAT)) * SUB.OtherAmount AS DECIMAL(15, 2))END 
	  FROM #SubledgerASCtest SUB
	 INNER JOIN (SELECT DISTINCT AccountingTreatmentID,
	                    Frequency
	               FROM Accounting.at.AccountingTreatmentCustomizations) a
	    ON a.AccountingTreatmentID                  = SUB.AccountingTreatmentID
	  LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RTOCUSD
	    ON RTOCUSD.ISOCode COLLATE DATABASE_DEFAULT = SUB.ConversionCode
	   AND RTOCUSD.JoinMonth                        = STUFF(SUB.Period, 5, 1, '/')
	 INNER JOIN Accounting.at.AccountingTreatmentAmount c
	    ON c.L01                                    = SUB.L01 COLLATE DATABASE_DEFAULT  AND c.Source =sub.SourceSystem
	   AND c.GD9 IS NULL
	  LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1
	    ON RT1.ISOCode COLLATE DATABASE_DEFAULT     = Amount_currencycode
	   AND RT1.JoinMonth                            = STUFF(SUB.Period, 5, 1, '/')
	 WHERE 
	  JournalSource IN ('CASHR')
	   AND SUB.Period  = @iPeriod
	   AND SUB.SourceSystem = 'Genius'
	   AND SUB.LegalEntity ='ASC'
	   --AND ( NULLIF(LTRIM(RTRIM(@SourceSystem)), '') IS NULL
	   --   OR SUB.SourceSystem IN ( CASE
	   --                                 WHEN @SourceSystem = 'DRAGON' THEN 'IVOS' END,
	   --                            CASE
	   --                                 WHEN @SourceSystem <> 'DRAGON' THEN @SourceSystem
	   --                                 ELSE @SourceSystem END ))
	   AND a.Frequency = 2
	
	   
	/***************************************************************************************************************************************************/
	--Balance Cash AT Amount to FX account
	/*****************************************************************************************************************************************************/
	 
	INSERT INTO #SubledgerASCtest
	        ( --OrigSubLedgerID ,
	          AccountingTreatmentID ,
	          Period ,
	          AccountCode ,
	          TransactionDate ,
	          Amount ,
	          DebitCredit ,
	          ConversionCode ,
	         -- ConversionRate ,
	          OtherAmount ,
	          JournalType ,
	          JournalSource ,
	          TransactionReference ,
	          Description ,
	          LegalEntity ,
	          L01 ,
	          L02 ,
	          L03 ,
	          L04 ,
	          L05 ,
	          L06 ,
	          L07 ,
	          L08 ,
	          L09 ,
	          L10 ,
	          SubjectToPooling ,
	          SubjectToICP ,
	          SubjectToICPAssumption ,
	          --DueDate ,
	          DateAdded ,
	         -- CATA_LOB ,
			  AUDIT_NBR ,
			  AllocationNumber ,
	          SourceSystem ,
	         TRANS_REF1,-- Policy_Number ,
	         -- PaymentMethod ,
	         -- ICPPercentage ,
	        --  CommissionICPPercent ,
	        --	  FETICPPercent ,
	          ReportingAmount_3 ,
	          ReportingAmount_4 ,
	          GeneralDesc ,
	          --GD9 ,
	         -- Frequency,
			  GD8,--GD7,
			  AT_RECON_ID,
			  Cash_audit_nbr,
			  Transdesc
	        )
	
	
	SELECT  --99999999  AS SubLedgerID2,
	          AccountingTreatmentID ,
	          Period ,
	         70301 AS  AccountCode ,
	          TransactionDate ,
	          SUM(amount) * -1   AS Amount ,
	         CASE WHEN SUM(amount * -1) > 0 THEN 'D'
	                     ELSE  'C'       END AS DebitCredit  ,
	         'USD' ConversionCode ,
	        --  ConversionRate ,
	          0.00   AS otheramount  ,
	          JournalType ,
	          JournalSource ,
	          TransactionReference ,
	          Description ,
	          LegalEntity ,
	          L01 ,
	          L02 ,
	          L03 ,
	          L04 ,
	          L05 ,
	          L06 ,
	          L07 ,
	          L08 ,
	          L09 ,
	          L10 ,
	          SubjectToPooling ,
	          SubjectToICP ,
	          SubjectToICPAssumption ,
	          --DueDate ,
	         --GETDATE() DateAdded ,
			 '1990-01-01' DateAdded ,
	         -- CATA_LOB ,
			  AUDIT_NBR ,
			  AllocationNumber ,
	          SourceSystem ,
	          TRANS_REF1,-- Policy_Number ,
	         -- PaymentMethod ,
	         -- ICPPercentage ,
	         -- CommissionICPPercent ,
	         -- FETICPPercent ,
	            0.01  * SIGN(SUM(Amount) * -1 )   AS ReportingAmount_3 ,
	          0 AS  ReportingAmount_4 ,
	          GeneralDesc ,
	         -- GD9 ,
	         -- Frequency,
			 GD8,--GD7,
			 AT_RECON_ID,
			 Cash_audit_nbr,
			 Transdesc
	  FROM #SubledgerASCtest WHERE SourceSystem ='Genius' AND Period =@iPeriod AND JournalSource ='cashr'	 
	    AND LegalEntity ='ASC' 
	GROUP BY  AccountingTreatmentID ,
	          Period , 	         
	          TransactionDate , 	          
	        --  ConversionRate ,	          
	          JournalType ,
	          JournalSource ,
	          TransactionReference ,
	          Description ,
	          LegalEntity ,
	          L01 ,
	          L02 ,
	          L03 ,
	          L04 ,
	          L05 ,
	          L06 ,
	          L07 ,
	          L08 ,
	          L09 ,
	          L10 ,
	          SubjectToPooling ,
	          SubjectToICP ,
	          SubjectToICPAssumption ,
	         -- DueDate ,	          
	        --  CATA_LOB ,
			  AUDIT_NBR ,
			  AllocationNumber ,
	          SourceSystem ,
	           TRANS_REF1 ,
	          --PaymentMethod ,
	         -- ICPPercentage ,
	        --  CommissionICPPercent ,
	         -- FETICPPercent , 
	          GeneralDesc ,
	         -- GD9 ,
	         -- Frequency,
			 GD8,--GD7,
			 AT_RECON_ID,
			 Cash_audit_nbr,
			 Transdesc
	HAVING  SUM(amount)  <> 0  
	SET @ipmx = @ipmx - 1
	END
	
	/* Below logic is used to update transactions with zero allocation number based on statsLedgerseq or Cash_audit_nbr */	
	UPDATE		T
	SET			T.AllocationNumber = A.AllocationNumber
	FROM		#SubledgerASCtest  T
	INNER JOIN 
				(
				  SELECT DISTINCT 
						  allocationNumber
						, AuditNumber
						, statsLedgerseq 
				  FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT_alloc alloc(NOLOCK) 
				  WHERE source_key =2
				  AND	CAST(statsLedgerseq AS VARCHAR(100)) IN ( SELECT AUDIT_NBR FROM #SubledgerASCtest WHERE AllocationNumber = 0)
				) A
	ON			T.AUDIT_NBR = A.statsLedgerseq

	UPDATE		C
	SET			C.AllocationNumber = S.AllocationNumber	
	FROM		#SubledgerASCtest S
	Inner JOIN	#SubledgerASCtest C
	ON			S.AUDIT_NBR = C.Cash_audit_nbr
	WHERE		C.AllocationNumber = 0

	/* Below logic is used to update transactions with correct allocation number if an audit number has multiple allocation numbers */
	UPDATE		S
	SET			S.AllocationNumber = alloc.AllocationNumber	
	FROM		#SubledgerASCtest S
	Inner JOIN	EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT_alloc alloc(NOLOCK)
	ON			CAST(S.Audit_nbr AS VARCHAR(100))= CAST(alloc.AuditNumber AS VARCHAR(100))
	AND			(S.otheramount = alloc.ALLOC_AMT_ORIG * -1)

	/* Below logic used to get allocation numbers for zero cash based Trans Desc */
	DROP TABLE IF EXISTS #transdesc
	SELECT	 Audit_nbr
			,Transdesc 
	INTO	#transdesc 
	FROM	#SubledgerASCtest
	WHERE	Allocationnumber = 0 
	AND		(Accountcode like '10%' OR Accountcode = '70301')
	
	DROP TABLE IF EXISTS #transdescalloc
	SELECT DISTINCT 
				 T.Audit_nbr
				,U.Transdesc
				,U.allocationnumber 
	INTO		#transdescalloc 
	FROM		#transdesc T 
	INNER JOIN	#SubledgerASCtest U
	ON			T.Transdesc = U.Transdesc
	WHERE		Allocationnumber <> 0
	
	UPDATE		U
	SET			U.AllocationNumber = A.AllocationNumber
	FROM		#transdescalloc A
	INNER JOIN	#SubledgerASCtest U
	ON			A.Audit_nbr = U.Audit_nbr
	WHERE		U.Allocationnumber = 0	

	/* Below logic is used to get L10 Code for 70301 from underwriting table(Data With L10_UW) */
	DROP TABLE IF EXISTS #SubledgerASCL10UW
	SELECT	S.*, NULL L10UW
	INTO	#SubledgerASCL10UW
	FROM	#SubledgerASCtest S

	DROP TABLE IF EXISTS #Transref
	SELECT	DISTINCT LEFT(TRIM(TRANS_REF1),11) AS TRANS_REF1
	INTO	#Transref 
	FROM	#SubledgerASCL10UW
	WHERE	AccountCode = '70301'
	AND		ISNULL(NULLIF(TRANS_REF1,''),'') <> ''

	DROP TABLE IF EXISTS #Transref_update
	SELECT		DISTINCT 
				 mpd.PLCY_NBR
				,LEFT(rdu.L10,3)			AS L10_UW
				,SUM(transaction_amount)	AS SumTA
	INTO		#Transref_update
	FROM		EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu WITH(NOLOCK)
	INNER JOIN	EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK) 
	ON			mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID collate Database_Default
	JOIN		EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY c 
	ON			c.BE_ID = rdu.ORIG_ORIG_CURR_OID collate Database_Default
	INNER JOIN	#Transref T 
	ON			T.TRANS_REF1 = mpd.PLCY_NBR collate Database_Default
	WHERE		rdu.source_key IN (2) 
	AND			rdu.MBU ='asc'
	AND			rdu.accounting_period_date >= '2001-09-01'
	AND			ISNULL(rdu.is_procede,0)=0	
	GROUP BY	mpd.PLCY_NBR, LEFT(rdu.L10,3)
	ORDER BY	1

	ALTER TABLE #SubledgerASCL10UW ALTER COLUMN L10UW varchar(10);

	UPDATE		S
	SET			S.L10UW = A.L10_UW
	FROM		#SubledgerASCL10UW S
	LEFT JOIN	#Transref_update A 
	ON			LEFT(S.TRANS_REF1,11) = A.PLCY_NBR collate Database_Default
	AND			S.AccountCode = '70301'

	UPDATE		S
	SET			S.L10UW = A.L10_UW
	FROM		#SubledgerASCL10UW S
	INNER JOIN	(
					 SELECT DISTINCT 
								 Mi.PLCY_NBR
								,Mi.L10_UW
					 FROM		#Transref_update Mi
					 INNER JOIN	#Transref_update Mx
					 ON			Mi.PLCY_NBR = Mx.PLCY_NBR collate Database_Default
					 AND		Mi.SumTA > Mx.SumTA
				) A 
	ON			LEFT(S.TRANS_REF1,11) = A.PLCY_NBR collate Database_Default
	AND			S.AccountCode = '70301'

	/* Logic to get data for cash allocation nummbers */
	DROP TABLE IF EXISTS #CashAlloc
	SELECT  DISTINCT AllocationNumber 
	INTO	#CashAlloc
	FROM	#SubledgerASCL10UW 
	WHERE	ISNULL(L10UW, LEFT(L10,3)) IN ('OIF','SIF')
	AND		ISNULL(NULLIF(TRANS_REF1,''),'') = ''
	AND		AccountCode NOT IN ('70301')

	/* Final Select to get cash allocation nummbers */
	INSERT INTO EDW_PREPROD.dbo.LOOKUP_GENIUS_FinalCashAlloc
	SELECT		 S.Period
				,S.AccountCode
				,S.Amount
				,S.DebitCredit
				,S.ConversionCode
				,S.otheramount
				,S.JournalType
				,S.JournalSource
				,S.TransactionReference
				,S.Description
				,S.LegalEntity
				,S.L01
				,S.L02
				,S.L03
				,S.L10
				,S.Sourcesystem
				,S.ReportingAmount_3
				,S.AUDIT_NBR
				,LEFT(S.TRANS_REF1,11)			AS PolicyNumber
				,S.AllocationNumber
				,S.Transdesc
				,S.L10UW						AS L10_70301Updated
				,ISNULL(S.L10UW, LEFT(S.L10,3))	AS DerivedL10_All
				,LEFT(S.L10,3)					AS LeftofL10	
	FROM		#CashAlloc C
	LEFT JOIN	#SubledgerASCL10UW S
	ON			C.AllocationNumber = S.AllocationNumber

	/* Final select with underwriting L10 */
	INSERT INTO EDW_PREPROD.dbo.LOOKUP_GENIUS_SubledgerASCL10UW
	SELECT   Period
			,AccountCode
			,Amount
			,DebitCredit
			,ConversionCode
			,otheramount
			,JournalType
			,JournalSource
			,TransactionReference
			,Description
			,LegalEntity
			,L01
			,L02
			,L03
			,L10
			,Sourcesystem
			,ReportingAmount_3
			,AUDIT_NBR
			,LEFT(TRANS_REF1,11)		AS PolicyNumber
			,AllocationNumber
			,Transdesc
			,L10UW						AS L10_70301Updated
			,ISNULL(L10UW, LEFT(L10,3))	AS DerivedL10_All
			,LEFT(L10,3)				AS LeftofL10	
	FROM	#SubledgerASCL10UW
		
	/*Gather info for etl_controller*/
		
	SET		@vn_last_processed_event_id  =  SCOPE_IDENTITY()
	SELECT  @vn_max_event_id  =  ISNULL(@vn_last_processed_event_id,
	                                 @vn_max_event_id)

	SET @vs_user_message  =  'FXGainLossReport Lookup tables for ' + @vsAccountingPeriod + ' have been loaded'

	ENDPROC:

		SET @vdt_process_end_datetime  =  CURRENT_TIMESTAMP
                                         
		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller 
				@ps_process_name  =  @vs_process_name,
				@pn_rows_processed  =  @vn_rows_processed,
				@pdt_data_datetime  =  @vdt_data_datetime,
				@pdt_process_start_datetime  =  @vdt_process_start_datetime,
				@pdt_process_end_datetime  =  @vdt_process_end_datetime,
				@pn_error_number  =  @vn_error, @ps_comment  =  @vs_user_message,
				@pn_max_processed_event_id  =  @vn_max_event_id	
END TRY

BEGIN CATCH 
        

        SET @vdt_process_end_datetime  =  CURRENT_TIMESTAMP

        SET @vs_user_message  =  'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name  =  @vs_process_name,
            @pn_rows_processed  =  @vn_rows_processed,
            @pdt_process_start_datetime  =  @vdt_process_start_datetime,
            @pdt_data_datetime  =  @vdt_data_datetime,
            @pdt_process_end_datetime  =  @vdt_process_end_datetime,
            @pn_error_number  =  @vn_error, @ps_comment  =  @vs_user_message,
            @pn_max_processed_event_id  =  @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name  =  @vs_process_name,
            @object_name  =  @vs_object_name, @user_message  =  @vs_user_message,
            @status  =  0, @remedy  =  'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message  =  ERROR_MESSAGE() ;
        SET @vn_error_severity  =  ERROR_SEVERITY() ;
        SET @vn_error_state  =  ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

