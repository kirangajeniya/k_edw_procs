-- Database: Accounting
-- Schema: AT
-- Procedure: usp_getat_Cash_Genius


	/*****************************************************************************
	**		Name:	[AT].[usp_getat_Cash_Genius]
	**		Desc:	Load cash treatment for all under genius source
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2024-10-04  Kanagavel A     To include hngkng branch to cash mapping
	**		2024-10-11  Kanagavel A     Add manchest bank GBP account to mapping
	**		2024-12-05	Somesh M		Update statement for mapping of AONB0007 account
	**		2024-01-29	Dhruv M			Update statement for mapping of 23108 account
	**		2024-03-25	Somesh M		Update statement for mapping of CBMRUS account
	******************************************************************************/


 CREATE     PROCEDURE  [AT].[usp_getat_Cash_Genius]
@SrcSystem VARCHAR(25)
AS 

 	SET NOCOUNT ON
	SET XACT_ABORT ON

	DECLARE @v_process_name VARCHAR(100) , -- sproc/process doing the work
	@v_source_name VARCHAR(75) , -- source of data
	@v_last_processed_audit_key BIGINT ,
	@v_max_audit_key BIGINT ,
	@v_max_external_event_id BIGINT,
	@v_checkpoint BIGINT ,
	@v_process_start_datetime DATETIME , -- run start time
	@v_process_end_datetime DATETIME , -- run end time
	@v_rows_processed BIGINT , -- rows inserted
	@v_data_datetime DATETIME , -- data processed up to
	@v_user_message VARCHAR(8000) ,
	@v_error INT ,
	@v_error_severity INT ,
	@Period_AR datetime = at.get_accounting_period(),
	@Period VARCHAR(07),
	@v_error_state INT, 
	@qry varchar(MAX), 
	@v_from VARCHAR(21), 
	@v_to VARCHAR(21) 

	SET @v_error = 0
	SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'        + OBJECT_NAME(@@PROCID)

	SET @v_rows_processed = 0
	SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT  @v_data_datetime = data_datetime,
	   @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
	   @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
	FROM    etl.dbo.etl_controller
	WHERE   process_name = @v_process_name

BEGIN TRY

SET @Period = convert(varchar(4),Year(@Period_AR) ) + '0' + Right('0'+convert(varchar(2),month(@Period_AR)),2)

		IF object_id('accounting.dbo.Genius_Acc_Map') is null
			Begin
				Create table dbo.Genius_Acc_Map 
							(
							Account_Master_Seq varchar(50),
							company varchar(50),
							Branch varchar(50),
							Cost_center varchar(500),
							Account varchar(50),
							Sub_Acc varchar(50),
							Minor_Type varchar(50),
							Sun_GL_Account varchar(50)
							)

				insert into   accounting.[dbo].[Genius_Acc_Map]   

				SELECT   BLMPNB Account_Master_Seq,
						 BLCNCD company,    
						 ISNULL( BLMABN , '') Branch,  
						 ISNULL( AZAI35 , '') Cost_Center, 
						 ISNULL( BLMHCD,'') Account,  
						 ISNULL(AZAI36,'') Sub_Acc, 
						 ISNULL(BLO0CD, '') Minor_TYPE, 
						 ISNULL(AZAI19, '') Sun_GL_Account
		 
				FROM  
				 [SRC_GENIUS_DB].dbo.ZABLDF00_AccountMaster left outer join  [SRC_GENIUS_DB].dbo.CAIAZF00_AIGAdditionalDetails 
				 on  case when AZCNCD ='AWSL' Then 'DSI'
				 Else AZCNCD End =BLCNCD 
				 and AZAI46 = BLMABN 
				 and AZAI35=BLB541 
				 and AZAI34=BLMHCD 
				 and AZAI36 = BLMECD 
		          
 				 ORDER BY        
					BLMPNB, AZCNCD, AZAI46, AZAI35, AZAI34, AZAI36   

				update  accounting.[dbo].[Genius_Acc_Map]
				set Sun_GL_Account = '2111'
				where Minor_TYPE ='BRK' and Sun_GL_Account =''

				UPDATE  accounting.[dbo].[Genius_Acc_Map]
				SET Sun_GL_Account = '4311'  
				WHERE Minor_TYPE ='RI' AND Sun_GL_Account =''
		 
			END
		ELSE
			BEGIN
				truncate table accounting.[dbo].[Genius_Acc_Map] 

				insert into   accounting.[dbo].[Genius_Acc_Map]  
				SELECT   BLMPNB Account_Master_Seq,
						 BLCNCD company,    
						 ISNULL( BLMABN , '') Branch,  
						 ISNULL( AZAI35 , '') Cost_Center, 
						 ISNULL( BLMHCD,'') Account,  
						 ISNULL(AZAI36,'') Sub_Acc, 
						 ISNULL(BLO0CD, '') Minor_TYPE, 
						 ISNULL(AZAI19, '') Sun_GL_Account
		 
				FROM  
				 [SRC_GENIUS_DB].dbo.ZABLDF00_AccountMaster left outer join  [SRC_GENIUS_DB].dbo.CAIAZF00_AIGAdditionalDetails 
				 on  case when AZCNCD ='AWSL' Then 'DSI'
				 Else AZCNCD End =BLCNCD 
				 and AZAI46 = BLMABN 
				 and AZAI35=BLB541 
				 and AZAI34=BLMHCD 
				 and AZAI36 = BLMECD 
		          
 				 ORDER BY        
					BLMPNB, AZCNCD, AZAI46, AZAI35, AZAI34, AZAI36   
					
				update  accounting.[dbo].[Genius_Acc_Map]
				set Sun_GL_Account = '2111' 
				where Minor_TYPE ='BRK' and Sun_GL_Account =''

				UPDATE  accounting.[dbo].[Genius_Acc_Map]
				SET Sun_GL_Account = '4311'
				WHERE Minor_TYPE ='RI' AND Sun_GL_Account =''
				 
			END
			
			--update 23003 to 14001 for ASIA Singapore
			UPDATE  accounting.[dbo].[Genius_Acc_Map]
			SET Sun_GL_Account = '2111'
			WHERE  company ='awsp' and branch='SINGAST '
			and Sun_GL_Account ='4323'
			
			--update 23003 to 14001 for ASIA Hongkong and Europe
			UPDATE  accounting.[dbo].[Genius_Acc_Map]
			SET Sun_GL_Account = '2111'
			WHERE  company  IN ('AWAE    ','AWAS    ')
			AND branch IN ('LONDON  ','HNGKAST ')
			and Sun_GL_Account ='4323'
			
			--update 14013 to 14001 for ASIA Hongkong and Europe
			UPDATE  accounting.[dbo].[Genius_Acc_Map]
			SET Sun_GL_Account = '2111'
			WHERE  company IN ('AWAE    ','AWAS    ')
			AND branch    IN ('LONDON  ','HNGKAST ','Dublin')
			and Sun_GL_Account ='2110'

			--#SF-162: update to 14001 for Minor_Type 'THP' (issue found for accounts ZURI0145, CHUB0095) 
			UPDATE 	accounting.[dbo].[Genius_Acc_Map]
			SET		Sun_GL_Account = '2111'
			WHERE	Minor_TYPE = 'THP'
			AND		Sun_GL_Account =''

			/*Start- SF-47: Added Cash Accounts for CBDLEU & CBDLUS*/
			UPDATE  accounting.[dbo].[Genius_Acc_Map]
			SET Sun_GL_Account = '10813'
			WHERE  company IN ('AWAE    ')
			AND branch    IN ('DUBLIN  ')
			and account ='CBDLEU    '

			UPDATE  accounting.[dbo].[Genius_Acc_Map]
			SET Sun_GL_Account = '10812'
			WHERE  company IN ('AWAE    ')
			AND branch    IN ('DUBLIN  ')
			and account ='CBDLUS  '
			/*End- SF-47: Added Cash Accounts for CBDLEU & CBDLUS*/

			--SF-210: Update statement for Mapping of DEUUSD account
			UPDATE  accounting.[dbo].[Genius_Acc_Map]
			SET Sun_GL_Account = '10518'
			WHERE  company IN ('AWAS    ')
			AND branch    IN ('HNGKAST  ','HNGKNG')
			and account ='DEUUSD'
			and Minor_Type = 'BNK'

			UPDATE  accounting.[dbo].[Genius_Acc_Map]
			SET Sun_GL_Account = '10803'
			WHERE  company IN ('AWAE')
			AND branch    IN ('MANCHEST')
			AND Account ='CBMRGB'
			and Minor_Type = 'BNK'

			/*SF-330: Update statement for mapping of AONB0007 account*/
			update Accounting.dbo.Genius_Acc_Map
			SET Sun_GL_Account ='2111'
			WHERE Account ='AONB0007' 
			AND Sun_GL_Account ='4311'
			AND Minor_Type ='RI'
			AND Branch ='DUBLIN'
			AND company ='AWAE'
			
			/*SF-324: Update statement for mapping of 23108 account*/
			UPDATE ACCOUNTING.[DBO].[GENIUS_ACC_MAP]
			set Sun_GL_Account = 23108
			where company = 'AWOZ' and
			Branch = 'BRISBANE' and
			Account = 'ARAG0027' and
			Minor_Type = 'BRK' and
			Sun_GL_Account = 2111

			/*FINBAU-373: Update statement for mapping of CBMRUS account*/
			UPDATE 	accounting.[dbo].[Genius_Acc_Map] 
			SET		Sun_GL_Account = '10156'
			WHERE	Minor_TYPE = 'BNK'
			AND BRANCH= 'MANCHEST' 
			AND ACCOUNT = 'CBMRUS'
			AND COMPANY = 'AWAE'
			AND	Sun_GL_Account =''

 
		 delete from accounting.dbo.Genius_Acc_Map where Sun_GL_Account ='' 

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
						/* Start SF-162: Added filter on audit number as well to get correct audit number against zero allocation number. */
						ELSE IF ( @alloc_nbr = 0 )
							BEGIN
								INSERT INTO #cash_1 
									SELECT TOP 1  @auditnumber ,   zse5.E5TAQV, -- zsm4.M4MINB,
									@accountcode,  @amt, 0, -- @amt/E5TARN, 
									E5M1CD -- M4OSCD
									, @accountingperiod,@transactiondate,zse5.E5RXST ,@LE -- E5RXST , E5TRRF, E5E0F8,E5TARN, M4E5AB,E5E5AB, M4OSCD,*
									FROM SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5  INNER JOIN SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 ON zsm4.M4MINB = zse5.E5MINB  --changed to E5MINB based on Ajay kumar input during 201805 ME issue
									WHERE zsm4.M4OOCD = @alloc_nbr AND zse5.E5TAQV = @auditnumber  
									ORDER BY zsm4.M4MINB
							END
						/* End SF-162*/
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

		FROM accounting.at.AccountingTreatment at INNER JOIN at.AccountingTreatmentCustomizations  ac ON at.AccountingTreatmentID = ac.AccountingTreatmentID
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

			 
		INSERT INTO [Accounting].[at].[SubLedger_Details]
		        ( [AccountingTreatmentID] ,
		          [Period] ,
		          [AccountCode] ,
		          [TransactionDate] ,
		          [Amount] ,
		          [DebitCredit] ,
		          [ConversionCode] ,		         
		          [OtherAmount] ,
		          [JournalType] ,
		          [JournalSource] ,
		          [TransactionReference] ,
		          [Description] ,
		          [LegalEntity] ,
		          [L_01] ,
		          [L_02] ,
		          [L_03] ,
		          [L_04] ,
		          [L_05] ,
		          [L_06] ,
		          [L_07] ,
		          [L_08] ,
		          [L_09] ,
		          [L_10] ,		        
		          
		          [DateAdded] ,		          
		          [SourceSystem] ,		         
		          [ReportingAmount_3] ,
		          [ReportingAmount_4] ,
		          [GeneralDesc] ,
		          [AUDIT_NBR] ,SubjectToPooling,SubjectToICP,SubjectToICPAssumption ,AT_RECON_ID
		           ,GD8
		        )
				 
		SELECT 
		 @AccountingTreatmentID,  @Period,
		ISNULL(m.Sun6_accountcode,C.Accountcode) AS accountcode,ISNULL(C.TransactionDate, CONVERT(INT,(CONVERT(VARCHAR(08), RDA.accounting_period_date,112))	)),
		C.Amount,C.DebitCredit,C.OriginalCurrencyCode, C.otheramount,C.JournalType, C.JournalSource,C.TransactionReference, C.Description, ISNULL(RDA.MBU, LE_V4.MBU_CODE), 
		 ISNULL(ISNULL(RDA.L01,  LE_V4.L01_ENTITY), ''), ISNULL(RDA.L02, ''), ISNULL(RDA.L03, ''), ISNULL(RDA.L04, ''),ISNULL( RDA.L05, ''),ISNULL( RDA.L06, ''), ISNULL(RDA.L07, ''), ISNULL(RDA.L08, ''), ISNULL(RDA.L09, ''),ISNULL( RDA.L10, ''), GETDATE(),
		 C.Sourcesystem   
		, CAST( CASE WHEN fx1.ExChangeRate IS NULL THEN NULL ELSE C.Amount/fx1.ExChangeRate END  AS DECIMAL(15,3)) AS Value3,
		  CAST( CASE WHEN fx2.ExChangeRate IS NULL THEN NULL ELSE C.Amount/fx2.ExChangeRate END  AS DECIMAL(15,3)) AS Value4,C.GD, ISNULL(C.auditnumber,0) ,0,0,0,0
		 -- , Round( case when cast(fx1.ExChangeRate as decimal(15,3)) is null then Null else C.Amount/fx1.ExChangeRate End , 2) as Value3,
		 -- Round( case when cast(fx2.ExChangeRate as decimal(15,3)) is null then Null else C.Amount/fx2.ExChangeRate End  , 2) as Value4
		 ,GD8		
		 FROM   #Cash_final c LEFT OUTER JOIN  edw_preprod.WHSUSR.RS_DIRECT_ACCOUNT  RDA ON C.auditnumber = RDA.auditnumber
		 LEFT OUTER JOIN [dbo].[Genius_Cash_Account_Maping] m ON c.accountcode = m.Sun4_accountcode AND ISNULL(m.L01, '') = IIF(m.L01 IS NULL, '', RDA.L01) COLLATE Latin1_General_CI_AI
		 LEFT OUTER JOIN [dbo].[MBU_LegalEntity_Map_V6] LE_V4 ON C.SunGLLegalEntityCode = LE_V4.V4_LEGAL_ENTITY 
		  LEFT OUTER JOIN  [EDW_PREPROD].[dbo].[LOOKUP_ISO_CURRENCYRATES] fx1 ON fx1.ISOCode =RDA.RPTCURR1_CD AND REPLACE(fx1.JoinMonth, '/' ,'0')   =   @Period
		  LEFT OUTER JOIN  [EDW_PREPROD].[dbo].[LOOKUP_ISO_CURRENCYRATES] fx2 ON fx2.ISOCode =RDA.RPTCURR2_CD AND REPLACE(fx2.JoinMonth, '/' ,'0')   =   @Period

		--WHERE ISNULL(RDA.L01,'') NOT IN ('AHO', 'ASG')


		SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	SET @v_process_end_datetime = CURRENT_TIMESTAMP

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pn_max_external_event_id = @v_max_external_event_id,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = NULL,
	@pn_max_processed_event_id = @v_max_audit_key, 
	@ps_parameter=@SrcSystem

END TRY

BEGIN CATCH
		IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION ;

		SET @v_process_end_datetime = CURRENT_TIMESTAMP
		SET @v_error = ERROR_NUMBER()
		SET @v_error_severity = ERROR_SEVERITY() ;
		SET @v_error_state = ERROR_STATE() ;

	SET @v_user_message = 'Error: Loading '  + @v_process_name
		+ ' data between event range '
		+ ISNULL(CAST(@v_from AS VARCHAR), 'NULL') + ' and '
		+ ISNULL(CAST(@v_to AS VARCHAR), 'NULL') + ' .'

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = @v_user_message,
		@pn_max_processed_event_id = @v_max_audit_key,
	@ps_parameter='Genius'
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

END CATCH







