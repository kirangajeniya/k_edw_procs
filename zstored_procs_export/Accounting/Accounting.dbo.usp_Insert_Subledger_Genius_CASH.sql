-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_Genius_CASH


CREATE PROCEDURE [dbo].[usp_Insert_Subledger_Genius_CASH]
		@Period varchar(07)
AS 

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

		update  accounting.[dbo].[Genius_Acc_Map]
		set Sun_GL_Account = '4311'  
		where Minor_TYPE ='RI' and Sun_GL_Account =''
 
	End
Else
	Begin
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

		update  accounting.[dbo].[Genius_Acc_Map]
		set Sun_GL_Account = '4311'
		where Minor_TYPE ='RI' and Sun_GL_Account =''
		 
	End
 
 Delete from accounting.[dbo].[Genius_Acc_Map] where Sun_GL_Account =''

 If  object_id('tempdb..#cash') is not null 
  Drop table #cash

select  distinct  rs.auditnumber, LEB_Map.SunGLLegalEntityCode ,GAM.SUN_GL_Account accountcode, 
 rs.CLSD_AMT_USD, rs.CLSD_AMT_orig,
  CONVERT(VARCHAR(3), ORGCUR.ORIG_CURR_CD)  OriginalCurrencyCode   
 ,Convert(Varchar(4),Year(rs.accounting_period_date)) + Right('00' + Convert(Varchar(2),Month(rs.accounting_period_date)),3) AccountingPeriod
 ,Convert(int,(Convert(Varchar(08),rs.accounting_period_date,112))	) as TransactionDate
  , zse5.E5RXST  as Transaction_type
  , Case when GAM.Account  ='INTFNDSG' Then 'SGTF'
         When GAM.Account  ='INTFNDOF' Then 'OFGTF'
	Else sa.T8   End 
	as SIF_OIF
into #cash
 
FROM edw_preprod.whsusr.rs_direct_account rs --LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TIME MT ON MT.BE_ID = rs.ACCOUNTING_DAY__OID
                                             inner JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW mt1 ON mt1.BE_ID = rs.TXN_TYPE_OID
											 LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ACCT_MSTR_EDW ATC ON ATC.BE_ID = RS.ACCT_MSTR_OID
											 LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5 	on   CONVERT(VARCHAR(10),zse5.E5TAQV ) = rs.auditnumber
											 inner join accounting.dbo.Genius_Acc_Map GAM on   GAM.Account_Master_Seq = ATC.ACCT_MSTR_CD COLLATE Latin1_General_CI_AI
											 LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR ON ORGCUR.BE_ID = rs.ORIG_ORIG_CURR_OID

LEFT OUTER JOIN DM_DataStandard.Genius.LegalEntityMapSunGL LEB_Map ON LEB_Map.LegalEntityCode =GAM.Company
                                                              AND LEB_MAP.BranchCode = GAM.Branch
Left outer join dbo.singapore_bank_account sa on  sa.AW_SunGL = GAM.SUN_GL_Account 
where
CONVERT(VARCHAR(4), YEAR(rs.accounting_period_date)) + RIGHT('00'+ CONVERT(VARCHAR(2), MONTH(rs.accounting_period_date)),3) = @Period --  '2014012'
--AND mt1.TXN_TYPE_CD IN ('CSH', 'JNL') 
and zse5.E5RXST in (1, 2) 
 -- and   GAM.SUN_GL_Account in ('9201'  )
  and TRANSDESC not like '%Year End - Contra%'
  and ATC.ACCT_CD <>'CEDCOM'
  and ATC.ACCT_CD <> 'RILAE'
  and ATC.mnr_ac_type_cd not in ('REV')
  and LEB_Map.SunGLLegalEntityCode in ('AHO', 'ASG')
-- and rs.Auditnumber ='3148544'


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
		where zse5.E5TAQV  =@auditnumber -- and zse5.E5E0F8 ='3'

		-- select @auditnumber, @alloc_nbr , @alloc_method

		If @alloc_method = '3'
			Begin
			    
				SELECT @alloc_nbr_1 =  BUOOCD FROM SRC_GENIUS_DB.dbo.ZSBUDF00_AllocationSession WHERE BURVAC =@alloc_nbr
				IF (select Sum( M4E5AB) from SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5  inner join SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 on zsm4.M4MINB = zse5.E5TAQV
						where zsm4.M4OOCD = @alloc_nbr_1 and zse5.E5TRRF  not in( 'CSH', 'JNL')) <>0.00

					Begin
					
						Insert into #cash_1 
						select  zsm4.M4MINB, @auditnumber , @LE, @accountcode,  M4E5AB*-1, M4E5AB*-1/E5TARN, M4OSCD, @accountingperiod,@transactiondate, zse5.E5RXST --, E5TRRF, E5E0F8,E5TARN, M4E5AB,E5E5AB, M4OSCD,*
						,null 
						from SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5  inner join SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 on zsm4.M4MINB = zse5.E5TAQV
						where zsm4.M4OOCD = @alloc_nbr_1 and zse5.E5TRRF  not in( 'CSH', 'JNL') and M4E5AB <>0.00

					End 
				Else
					Begin

						Insert into #cash_1 
						select Top 1  zsm4.M4MINB, @auditnumber , @LE, @accountcode,  @amt, @amt/E5TARN, M4OSCD, @accountingperiod,@transactiondate ,zse5.E5RXST -- E5RXST , E5TRRF, E5E0F8,E5TARN, M4E5AB,E5E5AB, M4OSCD,*
						,null 
						from SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5  inner join SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 on zsm4.M4MINB = zse5.E5TAQV
						where zsm4.M4OOCD = @alloc_nbr_1 -- and zse5.E5TRRF  not in( 'CSH', 'JNL')
						order by zsm4.M4MINB

					End

			End
		Else  
			Begin
			    IF 	(select sum( M4E5AB) from SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5  inner join SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 on zsm4.M4MINB = zse5.E5TAQV
					where zsm4.M4OOCD = @alloc_nbr and zse5.E5TRRF  not in( 'CSH', 'JNL')) <>0

					Begin
							Insert into #cash_1 
							select  zsm4.M4MINB, @auditnumber , @LE, @accountcode,  M4E5AB, M4E5AB/E5TARN, M4OSCD, @accountingperiod,@transactiondate,zse5.E5RXST -- E5RXST , E5TRRF, E5E0F8,E5TARN, M4E5AB,E5E5AB, M4OSCD,*
							,null 
							from SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5  inner join SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 on zsm4.M4MINB = zse5.E5TAQV
							where zsm4.M4OOCD = @alloc_nbr and zse5.E5TRRF  not in( 'CSH', 'JNL') and zsm4.M4MINB <>0
					End

				Else
					Begin
							Insert into #cash_1 
							select top 1  zsm4.M4MINB, @auditnumber , @LE, @accountcode,  @amt, @amt/E5TARN, M4OSCD, @accountingperiod,@transactiondate,zse5.E5RXST -- E5RXST , E5TRRF, E5E0F8,E5TARN, M4E5AB,E5E5AB, M4OSCD,*
							,null 
							from SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5  inner join SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 on zsm4.M4MINB = zse5.E5TAQV
							where zsm4.M4OOCD = @alloc_nbr  
							order by zsm4.M4MINB
					End
			End 

		
		Set @n = @n +1

 End
 ---------------------------------------------------
 ------ process 2111 data -----

 
 If  object_id('tempdb..#cash_2111') is not null 
 Drop table #cash_2111

 select  rank() over (order by Auditnumber) cnt, * into #cash_2111 from #cash where accountcode = '2111'
 -- select * from #cash_2111

  
  Insert into #cash_1 ( auditnumber, SunGLLegalEntityCode, Accountcode, CLSD_AMT_USD, CLSD_AMT_orig, OriginalCurrencyCode, AccountingPeriod , TransactionDate)
  select auditnumber, SunGLLegalEntityCode,Accountcode,CLSD_AMT_USD,CLSD_AMT_orig,OriginalCurrencyCode, @Period,@transactiondate 
  From  #cash_2111
  where Transaction_type in (1,2)




 declare @alloc_nbr_2 varchar (10)

 If  object_id('tempdb..#alloc_tbl') is not null 
 Drop table #alloc_tbl

 create table #alloc_tbl  
 ( id int identity(1,1),
   alloc_nbr varchar(10),
   Legalentity varchar(10)
   )

 
 -- Insert into #alloc_tbl (alloc_nbr,Legalentity)
   
 -- select distinct
 --   zsm4.M4OOCD,
	--c.SunGLLegalEntityCode
 
 -- from #cash_2111 c left outer join SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 on  zsm4.M4MINB = c.auditnumber
 -- --select * from #alloc_tbl


  If  object_id('tempdb..#auditnumber_tbl') is not null 
  Drop table #auditnumber_tbl

  -- select * from #auditnumber_tbl 
  create table #auditnumber_tbl  
 ( id int identity(1,1),
   auditnumber varchar(10),
   Legalentity varchar(10),
   journal_type Varchar(10)
   )

    insert into #auditnumber_tbl (auditnumber,Legalentity ,journal_type )

	select distinct  zsm4.M4MINB ,  LEB_Map.SunGLLegalEntityCode, E5TRRF --,* 
	from  SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5  inner join SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 on zsm4.M4MINB = zse5.E5TAQV
	inner join SRC_GENIUS_DB.dbo.ZSBUDF00_AllocationSession zsbu on zsm4.M4OOCD = zsbu.BUOOCD
	left outer join accounting.dbo.Genius_Acc_Map GAM on   GAM.Account_Master_Seq = zse5.E5MPNB
	LEFT OUTER JOIN DM_DataStandard.Genius.LegalEntityMapSunGL LEB_Map ON LEB_Map.LegalEntityCode =GAM.Company
																AND LEB_MAP.BranchCode = GAM.Branch
	where substring (cast(zsbu.BUSQTX as varchar(8)), 2, 4)   =  substring(@Period , 3, 2) + right(@Period  , 2)   
	AND zse5.E5TARI IN (1, 2, 3)
	and  GAM.SUN_GL_Account in ('2111'  )
	and LEB_Map.SunGLLegalEntityCode in ('AHO', 'ASG')
 


  declare @i int
  declare @max_i int
  declare @amount decimal(15,3) 
  declare @otheramt decimal(15,3)
  declare @amount_next decimal(15,3) 
  declare @otheramt_next decimal(15,3)
  declare @Currency_code varchar(3) 
  Declare @Woff_usd decimal(15,3) 
  Declare @Woff_orig decimal(15,3) 
  Declare @journal_type varchar(10)
  Declare @AuditAllocSeq int

  set @i =1
  set @max_i =( select max(id) from #auditnumber_tbl)
  
 while @i <= @max_i
  begin
   -- M4B308 CurAmtOrig, M4B309 CurAmtUSD M4MQNB AuditAllocSeq,zsm4.M4OOCD AllocNo
   select @alloc_nbr_2 = auditnumber ,
		  @LE = Legalentity,
		  @journal_type = journal_type
   from #auditnumber_tbl where id = @i
 

 
    	select top 1  @amount =  M4B309
			         ,@otheramt = M4B308
			         ,@Currency_code = E5M1CD -- M4OSCD
 
        from   SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4  inner join SRC_GENIUS_DB.dbo.ZSBUDF00_AllocationSession zsbu on zsm4.M4OOCD = zsbu.BUOOCD
		inner join SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5   on zsm4.M4MINB = zse5.E5TAQV
        where zsm4.M4MINB = @alloc_nbr_2
		and   substring (cast(zsbu.BUSQTX as varchar(8)), 2, 4)   =  substring(@Period, 3, 2) + right(@Period, 2)  
		order by M4MQNB

		select  @AuditAllocSeq = Max(M4MQNB) + 1
		from  SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 inner join SRC_GENIUS_DB.dbo.ZSBUDF00_AllocationSession zsbu on zsm4.M4OOCD = zsbu.BUOOCD
        where zsm4.M4MINB = @alloc_nbr_2
		and   substring (cast(zsbu.BUSQTX as varchar(8)), 2, 4)   =  substring(@Period, 3, 2) + right(@Period, 2)  
		
        set @amount_next = 0
		set @otheramt_next = 0

        select        @amount_next =  M4B309
			         ,@otheramt_next = M4B308
			         --,@Currency_code = M4OSCD
 
        from   SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4  --inner join SRC_GENIUS_DB.dbo.ZSBUDF00_AllocationSession zsbu on zsm4.M4OOCD = zsbu.BUOOCD
        where zsm4.M4MINB =   @alloc_nbr_2
		and   M4MQNB =  @AuditAllocSeq

		IF @amount_next is null   set @amount_next = 0
		IF @otheramt_next is null set @otheramt_next = 0
		
		select @amount = (@amount -@amount_next) *-1 , @otheramt = (@otheramt - @otheramt_next) *-1
        
	--	Select @amount, @otheramt


	Insert into #cash_1 ( auditnumber, SunGLLegalEntityCode, Accountcode, CLSD_AMT_USD, CLSD_AMT_orig, OriginalCurrencyCode, AccountingPeriod , TransactionDate)
	select  @alloc_nbr_2, @LE, '2111', @Amount, @otheramt, @Currency_code, @Period, @transactiondate
	 

	-- select *      from #cash_1  select   * from #cash_2111 where auditnumber ='3164608'

	Set @i = @i +1 

  End

 -------------------------


Update C
set C.Originalcurrencycode = ISOCode
--select C.Originalcurrencycode , ISOCode
From  #Cash_1 C inner join (select distinct CurrencyCode, ISOCode  from [EDW_PREPROD].[dbo].[LOOKUP_ISO_CURRENCYRATES] ) FX on c.OriginalCurrencyCode = FX.CurrencyCode  


declare @AccountingTreatmentID int
select @AccountingTreatmentID = accountingTreatmentID from accounting.admin.accountingtreatment where treatment = 'Genius CASH'
--select @AccountingTreatmentID

If  object_id('tempdb..#Cash_final') is not null 
Drop table #Cash_final


select @AccountingTreatmentID as AccountingTreatmentID
	, AccountingPeriod 
	, accountcode
	, TransactionDate
	, cast( CLSD_AMT_USD as decimal(15,3)) Amount
	, case when CLSD_AMT_USD > 0 Then 'D' Else 'C' End DebitCredit,
	OriginalCurrencyCode,
	cast( CLSD_AMT_orig as decimal(15,3)) otheramount,
	'GNS' JournalType,
	'GNS' JournalSource,
	'Various' TransactionReference,

	'Genius Cash Data' Description ,
	SunGlLegalEntityCode LegalEntity,
'' ANAL_T0,
'' ANAL_T1,
'' ANAL_T2,
'' ANAL_T3,
'' ANAL_T4,
'' ANAL_T5,
'' ANAL_T6,
'' ANAL_T7,
'' ANAL_T8,
'' ANAL_T9,
getdate() dateadded,
'Genius'  Sourcesystem
 ,auditnumber
 ,SIF_OIF
into #Cash_final
From  #Cash
where accountcode not in ( '9201', '2111') and CLSD_AMT_USD <>0

Union All


select @AccountingTreatmentID , AccountingPeriod , accountcode, TransactionDate,   cast( CLSD_AMT_USD as decimal(15,3)), 
       case when CLSD_AMT_USD > 0 Then 'D' Else 'C' End,
OriginalCurrencyCode,
cast( CLSD_AMT_orig as decimal(15,3)),
'GNS',
'GNS',
'Various',

'Genius Cash Data',
SunGlLegalEntityCode,
'',
'',
'',
'',
'',
'',
'',
'',
'',
'',
getdate(),
'Genius'
 ,auditnumber
 ,SIF_OIF
From  #Cash_1
where CLSD_AMT_USD <>0

Insert into [Accounting].[dbo].[SubLedger] 
(     [AccountingTreatmentID]
      ,[Period]
      ,[AccountCode]
      ,[TransactionDate]
      ,[Amount]
      ,[DebitCredit]
      ,[ConversionCode]
      ,[OtherAmount]
      ,[JournalType]
      ,[JournalSource]
      ,[TransactionReference]
      ,[Description]
      ,[LegalEntity]
      ,[ANAL_T0]
      ,[ANAL_T1]
      ,[ANAL_T2]
      ,[ANAL_T3]
      ,[ANAL_T4]
      ,[ANAL_T5]
      ,[ANAL_T6]
      ,[ANAL_T7]
      ,[ANAL_T8]
      ,[ANAL_T9]
 
      ,[DateAdded]
 
      ,[SourceSystem]
	  ,[CATA_LOB]
 
	 )

select	C.AccountingTreatmentID,
		C.AccountingPeriod,
		C.accountcode,
		ISNULL(C.TransactionDate, Convert(int,(Convert(Varchar(08), RDA.accounting_period_date,112))	)) as TransactionDate,
		/*
		Case when C.LegalEntity = 'AHO' and C.OriginalCurrencyCode ='HKD' then c.otheramount
		     when C.LegalEntity = 'AHO' and C.OriginalCurrencyCode <>'HKD' then c.otheramount * fx.ExchangeRate /fx_HK.ExchangeRate
			 when C.LegalEntity = 'ASG' and C.OriginalCurrencyCode ='SGD' then c.otheramount
		     when C.LegalEntity = 'ASG' and C.OriginalCurrencyCode <>'SGD' then c.otheramount * fx.ExchangeRate /fx_SG.ExchangeRate
		Else C.Amount
		End as Amount,
		*/
		case when C.LegalEntity = 'AHO' Then C.Amount / fx_HK.ExchangeRate
		     when C.LegalEntity = 'ASG' Then C.Amount / fx_SG.ExchangeRate
	    Else C.Amount
		End as Amount,
		C.DebitCredit,
		Case when sa.AW_SunGl is not null Then sa.Currency_code 
		Else C.OriginalCurrencyCode Collate Latin1_General_CI_AI 
		end as OriginalCurrencyCode,
		Case when sa.AW_SunGl is not null and C.OriginalCurrencyCode Collate Latin1_General_CI_AI <> sa.currency_code and sa.currency_code  = 'USD' Then C.Amount
		Else C.otheramount End as otheramount,
		C.JournalType,
		C.JournalSource,
		C.TransactionReference,
		C.Description,
		C.LegalEntity,
		C.ANAL_T0,
 		--case when lob.LineOfBusinessCode is not null then 'I' else '' End as ANAL_T1,
		ISNULL(
		Convert(Varchar(15),Case
							When isNULL(ATP.AwwFlag,'N') = 'Y' Then
								--AWW Policy
								Case 
									When ATP.MasterAffiliateFlag = 'M' Then
										BTM.BusinessTypeCode + 'M'
									When ATP.MasterAffiliateFlag IN ('A','S') Then
										--Need to know the Branch of Master Policy
										APAE.AFFILIATE_GL_T1CODE Collate Latin1_General_CI_AI
								End
							Else
								--Not AWW Policy
								--Do the Regular thing for T1
								BTM.BusinessTypeCode
						End)
				 
				, '') as USE_ANAL_T1, 
		Case when ISNULL(lob.LineOfBusinessCode, '')='INT' Then 'GEN' else ISNULL(lob.LineOfBusinessCode, '') End,
		C.ANAL_T3,
		C.ANAL_T4,
		C.ANAL_T5,
		C.ANAL_T6,

		 
		ISNULL(br.BranchCode,'') as  Branch_Code,
		--Case when sa.AW_SunGl is not null Then sa.T8
		--Else
		--Convert(Varchar(10),
		--	CASE WHEN SIF_OIF = 'SIF' And C.LegalEntity = 'ASP' THEN 'SGTF'
		--		 WHEN SIF_OIF = 'OIF' And C.LegalEntity = 'ASP' THEN 'OFGTF'
		--		 WHEN SIF_OIF = 'SIF' And C.LegalEntity = 'ALB' THEN 'MYTF'
		--		 WHEN SIF_OIF = 'OIF' And C.LegalEntity = 'ALB' THEN 'OFGTF'
		--		 WHEN SIF_OIF = 'SIF' And C.LegalEntity = 'LSS' THEN 'SGTF'
		--		 WHEN SIF_OIF = 'OIF' And C.LegalEntity = 'LSS' THEN 'OFGTF'
  --               WHEN SIF_OIF = 'SIF' And C.LegalEntity = 'AHO' THEN 'SGTF'
		--		 WHEN SIF_OIF = 'OIF' And C.LegalEntity = 'AHO' THEN 'OFGTF'
  --               WHEN SIF_OIF = 'SIF' And C.LegalEntity = 'ASG' THEN 'SGTF'
		--		 WHEN SIF_OIF = 'OIF' And C.LegalEntity = 'ASG' THEN 'OFGTF'
		--	ELSE ''
		--	END)
		--End as GEN_INT_T8,
		ISnull(C.SIF_OIF, 
		Case when sa.AW_SunGl is not null Then sa.T8
		Else
		Convert(Varchar(10),
			CASE 
			  --   WHEN SIF_OIF = 'SIF' And C.LegalEntity = 'ASP' THEN 'SGTF'
				 --WHEN SIF_OIF = 'OIF' And C.LegalEntity = 'ASP' THEN 'OFGTF'
				 --WHEN SIF_OIF = 'SIF' And C.LegalEntity = 'ALB' THEN 'MYTF'
				 --WHEN SIF_OIF = 'OIF' And C.LegalEntity = 'ALB' THEN 'OFGTF'
				 --WHEN SIF_OIF = 'SIF' And C.LegalEntity = 'LSS' THEN 'SGTF'
				 --WHEN SIF_OIF = 'OIF' And C.LegalEntity = 'LSS' THEN 'OFGTF'
                 WHEN ATP.SIF_OIF = 'SIF' And C.LegalEntity = 'AHO' THEN 'SGTF'
				 WHEN ATP.SIF_OIF = 'OIF' And C.LegalEntity = 'AHO' THEN 'OFGTF'
                 WHEN ATP.SIF_OIF = 'SIF' And C.LegalEntity = 'ASG' THEN 'SGTF'
				 WHEN ATP.SIF_OIF = 'OIF' And C.LegalEntity = 'ASG' THEN 'OFGTF'
			ELSE ''
			END)
		End
		) as GEN_INT_T8,
		--C.ANAL_T8,
		C.ANAL_T9,
		C.dateadded,
		C.Sourcesystem,
		C.auditnumber


 from #Cash_final C   left outer join  edw_preprod.WHSUSR.RS_DIRECT_ACCOUNT  RDA on C.auditnumber = RDA.auditnumber
                      left outer join EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD on RDA.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
					  Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP 		ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
					  Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
					 -- Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB MTA  on MTA.BE_ID = RDA.TRANSACTION_ASLOB_OID
					 LEFT Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB on ATB.BE_ID = RDA.TXN_BRCH_OID
					 -- Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM on BTM.EdwBusinessTypeCode = ATP.US_BUSINESS_TYPE Collate Latin1_General_CI_AI
                      Left outer join (select LineOfBusinessCode,UPPER( EdwLineOfBusinessCode)  EdwLineOfBusinessCode	FROM DM_DataStandard.SunGL.LineOfBusinessMap Where Active = 1) lob on  Convert(Varchar(30),RTRIM(UPPER(CASE WHEN MPD.PLCY_PROD_DEPT_CD = 'P1' THEN MPD.PLCY_LOB_CD ELSE MPD.PLCY_PROD_DEPT_CD END))) = lob.EdwLineofBusinessCode Collate Latin1_General_CI_AI
					  Left outer join (  select distinct EdwBranchCode , BranchCode	FROM DM_DataStandard.SunGL.BranchMap Where Active = 1) br 
					  on br.EdwBranchCode = Case When isNULL(ATP.AwwFlag,'N') = 'Y' And ATP.MasterAffiliateFlag IN ('A','S') Then APAE.AFFILIATE_BRANCH_CD Collate Latin1_General_CI_AI
						                         ELSE ATB.TXN_BRCH_CD END
					  Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM
		              on BTM.EdwBusinessTypeCode = ATP.US_BUSINESS_TYPE Collate Latin1_General_CI_AI
					  inner join [EDW_PREPROD].[dbo].[LOOKUP_ISO_CURRENCYRATES] fx on fx.ISOCode = C.OriginalCurrencyCode and replace (fx.JoinMonth, '/' ,'0')  = @Period
					  inner join [EDW_PREPROD].[dbo].[LOOKUP_ISO_CURRENCYRATES] fx_HK on fx_HK.ISOCode ='HKD' and replace (fx_HK.JoinMonth, '/' ,'0')  = @Period
					  inner join [EDW_PREPROD].[dbo].[LOOKUP_ISO_CURRENCYRATES] fx_SG on fx_SG.ISOCode ='SGD' and replace (fx_SG.JoinMonth, '/' ,'0')  = @Period
					  Left outer join dbo.singapore_bank_account sa on  sa.AW_SunGL = C.accountcode  Collate Latin1_General_CI_AI


-- Update Null T8 code for ASG
declare @SIF_OIF varchar(10)
declare @subledgerid int

If  object_id('tempdb..#Audit') is not null 
Drop table #Audit

 create table #Audit 
 ( id int identity(1,1),
   SubLedgerID int,
   auditnumber varchar(10) 
 )

insert into #Audit (SubLedgerID, auditnumber)
Select SubLedgerID, CATA_LOB 
from [Accounting].[dbo].[SubLedger] 
where AccountingTreatmentID = @AccountingTreatmentID 
and period = @Period
and LegalEntity ='ASG'
and ANAL_T8 =''
and AccountCode in ('9201', '7891')
 

set @i =1
set @max_i =  ( select max(ID) from #Audit)

While @i <= @max_i

Begin

   select   @subledgerid = subledgerid, 
            @auditnumber = auditnumber
   From #Audit 
   Where id = @i

   			select top 1 @SIF_OIF = Case WHEN ATP.SIF_OIF = 'SIF'  THEN 'SGTF'
				                         WHEN ATP.SIF_OIF = 'OIF'  THEN 'OFGTF' 
									Else '' End
			 
			 from src_genius_db.dbo.zahfdf00_accountingactivitydtl a inner join src_genius_db.dbo.zahfdf00_accountingactivitydtl b on a.HFMvNB = b.HFMvNB 
		                                                  inner join SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4 on zsm4.M4MINB = b.HFMINB
														  inner join SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4_1 on zsm4.M4OOCD = zsm4_1.M4OOCD 
														  inner join SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5 on zsm4_1.M4MINB = zse5.E5TAQV 
														  left join EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD on MPD.plcy_nbr = E5TAQR Collate Latin1_General_CI_AI
								                          Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP         ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
		where a.HFMINB  =@auditnumber
		and a.HFMINB <> b.HFMINB
		and   E5TAQR  is not null
		and   E5TAQR  <> ''
		and ATP.SIF_OIF is not null

		Update [Accounting].[dbo].[SubLedger] 
		set anal_T8 = ISNULL(@SIF_OIF , '')
		Where SubLedgerID = @subledgerid

	Set @i= @i + 1

End

Truncate table #Audit

insert into #Audit (SubLedgerID, auditnumber)
Select SubLedgerID, CATA_LOB 
from [Accounting].[dbo].[SubLedger] 
where AccountingTreatmentID = @AccountingTreatmentID 
and period = @Period
and LegalEntity ='ASG'
and ANAL_T8 =''
and AccountCode not in ('9201', '7891')

set @i =1
set @max_i =  ( select max(ID) from #Audit)

While @i <= @max_i

Begin

   select   @subledgerid = subledgerid, 
            @auditnumber = auditnumber
   From #Audit 
   Where id = @i

   	select top 1 @SIF_OIF =  Case WHEN ATP.SIF_OIF = 'SIF'     THEN 'SGTF'
				                  WHEN ATP.SIF_OIF = 'OIF'     THEN 'OFGTF' 
							 Else '' End    
    from  
		                                                SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4  
														  inner join SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount zsm4_1 on zsm4.M4OOCD = zsm4_1.M4OOCD 
														  inner join SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5 on zsm4_1.M4MINB = zse5.E5TAQV 
														  left join EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD on MPD.plcy_nbr = E5TAQR Collate Latin1_General_CI_AI
								                          Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP         ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
		where zsm4.M4MINB   =@auditnumber
		and E5TAQR  is not null
		and E5TAQR  <> ''
		and ATP.SIF_OIF is not null

		Update [Accounting].[dbo].[SubLedger] 
		set anal_T8 = ISNULL(@SIF_OIF , '')
		Where SubLedgerID = @subledgerid
		 

   Set @i= @i + 1

End
