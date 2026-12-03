-- Database: IPC
-- Schema: dbo
-- Procedure: populate_policy_sp

CREATE PROCEDURE dbo.populate_policy_sp 
AS

/* 
    This procedure populates the Policy table.  It is basically a straight copy of the ZUMEDF00 table,
    with several transformations and lookups.  As each record gets loaded, it will be assigned a seqential
    value that will be stored as the [polciy key].

    This stored procedure assumes the population of the Policyy table is a complete refresh, and thus
    truncates the table before loading it.

    Tables Affected:
	-IPCre_Agency_Warehouse.dbo.Policy (Truncate/Insert)

    Stored Procedures Using this:
	-none

    Stored Procedures that are called from here:
	-convert_date_sp
	-lookup_name_involvement_sp
	-lookup_codes_sp

    Assumptions:
	-none

    Outstanding Issues:
	-none

    Modifications:
	-991208: Changed Cursor build to pull current records from ZUMADF00 and endorsements from ZUMEDF00. This change is being applied due to 
		  inconsistencies found between the two files 'Current' records.
	 -JH010423 Updated field lengths on variables to prevent truncation, updated insert into policy to specify field names
*/

--Target fields
DECLARE @policy_key 			int
DECLARE @current_flag 		char(15)
DECLARE @master_no 			char(6)
DECLARE @master_seq 		char(3)
DECLARE @master_ref 			char(15)
DECLARE @master_type 		char(11)
DECLARE @product_code 		char(6)
DECLARE @product_desc 		char(20)
DECLARE @assuming_company 	int
DECLARE @ceding_company 		int
DECLARE @program 			char(15)
DECLARE @original_ceding_company 	int
DECLARE @broker 			int
DECLARE @broker_ref 			char(15)
DECLARE @placing_broker 		int
DECLARE @placing_broker_ref 		char(15)
DECLARE @lead_reinsurer		int
DECLARE @underwriter 			int
DECLARE @loss_broker 		int
DECLARE @part_broker 		int
DECLARE @claimant 			int
DECLARE @maj_assured 		int
DECLARE @reinsurer 			int
DECLARE @ri_broker 			int
DECLARE @business_source 		char(15)
DECLARE @class_code 		char(4)
DECLARE @class_desc 		char(25)
DECLARE @contract_title 		char(30)
DECLARE @UW_Year 			int
DECLARE @written_date 		datetime
DECLARE @expiry_date 		datetime
DECLARE @inception_date 		datetime
DECLARE @orig_inception_date 	datetime
-- -JH010423 Updated field lengths on variables to prevent truncation
--DECLARE @contract_years 		char(10)
DECLARE @contract_years 		char(15) -- JH010423
DECLARE @endorsement_no 		char(3)
DECLARE @endorsement_start_date 	datetime
DECLARE @endorsement_end_date 	datetime
DECLARE @layer_no 			char(1)
-- -JH010423 Updated field lengths on variables to prevent truncation
--DECLARE @layer_desc 			char(15)
DECLARE @layer_desc 			char(30) --JH010423
DECLARE @producer_code 		char(3)
DECLARE @contract_type_code 	char(3)
DECLARE @contract_type_desc 	char(15)
DECLARE @contract_sub_type_code 	char(3)
DECLARE @contract_sub_type_desc 	char(15)
DECLARE @contract_status 		char(20)
DECLARE @terms_key 			int
DECLARE @authorised_flag 		char(15)
DECLARE @cancellable_flag 		char(3)
DECLARE @committed_flag 		char(3)
DECLARE @diary_key 			int
DECLARE @date_last_updated		datetime
DECLARE @user_last_updated		char(8)
DECLARE @internal_dups_flag 		char(10)--Accessory Fields
DECLARE @master_type_code 		char(1)
DECLARE @business_source_code 	char(4)
DECLARE @UW_Year_input  		int
DECLARE @written_date_input 		int
DECLARE @expiry_date_input 		int
DECLARE @inception_date_input 	int
DECLARE @orig_inception_date_input 	int
DECLARE @endorsement_start_date_input int
DECLARE @endorsement_end_date_input int
DECLARE @authorised_flag_code 	char(1)
DECLARE @cancellable_flag_code 	char(1)
DECLARE @committed_flag_code 	char(1)
DECLARE @endorsement_end_date_gen int
DECLARE @reference_dummy 		char(15)
DECLARE @date_last_updated_input	int
DECLARE @profit_commission		char(3)

--Control Flow fields
DECLARE @prev_master_no 		char(6)
DECLARE @prev_master_seq 		char(3)
DECLARE @prev_endorsement_start_date_input int
DECLARE @prev_endorsement_end_date_input int

/* Declare cursor to get all policy information */
BEGIN

-- NC991209: Change to pull from both ZUMADF00 and ZUMEDF00
DECLARE policy_cur CURSOR
FOR
SELECT 	A.MAMANU, 		--master no
	A.MAMASE, 		--master seq
	A.MAPORF, 		--master ref
	A.MAMAI1, 		--master type code
	A.MAMAPC, 		--product code
	B.KPKSSN, 		--product 
	A.MAMAT1, 		--business source code
	C.T1T1SD, 		--business source
	A.MAMAC1, 		--class code
	D.C1C1DS, 		--class desc
	A.MAMATI, 		--contract title
	A.MAUWYR,		--underwriting year
	A.MAMAWD, 		--written date
	A.MAEKDT, 		--expiry date
	A.MAICDT, 		--inception date
	A.MAOGIC, 		--original inception date
	E.AVAVCD, 		--contract years
	A.MAMAEO, 		--endorsement no
	A.MAMADS, 		--endorsement start date
	A.MAMADE, 		--endorsement end date
	A.MAMA2V, 		--layer no
	F.AVAVDS, 		--layer desc
	A.MADPCD, 		--producer code
	A.MAMJCD, 		--contract type code
	G.MJMJDS, 		--contract type desc
	A.MAMNCD, 		--contract sub-type
	H.MNMNDS, 		--contract sub-type desc
	I.RTSSDS, 		--contract status
	A.MAMAAU, 		--authorised flag
	A.MAMA3V, 		--cancellable flag
	A.MAMACT, 		--committed flaag
	A.MADTLU ,		--date last updated
	A.MAMALU		--user last updated
FROM 
	IPCre_Agency_Staging.dbo.ZPKPDF00 B, 
	IPCre_Agency_Staging.dbo.ZUMADF00 A LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHT1DF00 C 
		ON (A.MAMAT1=C.T1T1CD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHC1DF00 D ON (A.MAMAC1=D.C1C1CD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHAVDF00 E 
		ON (A.MAMA1W=E.AVVLCD AND A.MAMA1V=E.AVAVCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHAVDF00 F 
		ON (A.MAMA2W=F.AVVLCD AND A.MAMA2V=F.AVAVCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHMJDF00 G ON (A.MAMJCD=G.MJMJCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHMNDF00 H ON (A.MAMNCD=H.MNMNCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHRTDF00 I ON (A.MASSCD=I.RTSSCD) 
WHERE 
	A.MAMAPC=B.KPPRCO
UNION
SELECT 	A.MEMANU, 		--master no
	A.MEMASE, 		--master seq
	A.MEPORF, 		--master ref
	A.MEMAI1, 		--master type code
	A.MEPRCO, 		--product code
	B.KPKSSN, 		--product 
	A.MEMAT1, 		--business source code
	C.T1T1SD, 		--business source
	A.MEMAC1, 		--class code
	D.C1C1DS, 		--class desc
	A.MEMATI, 		--contract title
	A.MEUWYR,		--underwriting year
	A.MEMAWD, 		--written date
	A.MEEKDT, 		--expiry date
	A.MEICDT, 		--inception date
	A.MEOGIC, 		--original inception date
	E.AVAVCD, 		--contract years
	A.MEEDNO, 		--endorsement no
	A.MEMADS, 		--endorsement start date
	A.MEMADE, 		--endorsement end date
	A.MEMA2V, 		--layer no
	F.AVAVDS, 		--layer desc
	A.MEDPCD, 		--producer code
	A.MEMJCD, 		--contract type code
	G.MJMJDS, 		--contract type desc
	A.MEMNCD, 		--contract sub-type
	H.MNMNDS, 		--contract sub-type desc
	I.RTSSDS, 		--contract status
	A.MEMAAU, 		--authorised flag
	A.MEMA3V, 		--cancellable flag
	A.MEMACT, 		--committed flaag
	A.MEDTLU ,		--date last updated
	A..MEMALU		--user last updated
FROM 
	IPCre_Agency_Staging.dbo.ZPKPDF00 B, 
	IPCre_Agency_Staging.dbo.ZUMEDF00 A LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHT1DF00 C 
		ON (A.MEMAT1=C.T1T1CD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHC1DF00 D ON (A.MEMAC1=D.C1C1CD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHAVDF00 E 
		ON (A.MEMA1W=E.AVVLCD AND A.MEMA1V=E.AVAVCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHAVDF00 F 
		ON (A.MEMA2W=F.AVVLCD AND A.MEMA2V=F.AVAVCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHMJDF00 G ON (A.MEMJCD=G.MJMJCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHMNDF00 H ON (A.MEMNCD=H.MNMNCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHRTDF00 I ON (A.MESSCD=I.RTSSCD) 
WHERE 
	A.MEPRCO=B.KPPRCO
       AND NOT EXISTS
		( SELECT 'x'
		  FROM IPCre_Agency_Staging.dbo.ZUMADF00 X
		  where A.MEMANU = X.MAMANU
		      and A.MEMASE = X.MAMASE
		      and A.MEEDNO = X.MAMAEO )
ORDER BY  A.MAMANU,  A.MAMASE,  A.MAMAEO DESC

/* Comment out to pull from both ZUMADF00 and ZUMEDF00 --- NC991209
SELECT A.MEMANU, 		--master no
	A.MEMASE, 		--master seq
	A.MEPORF, 		--master ref
	A.MEMAI1, 		--master type code
	A.MEPRCO, 		--product code
	B.KPKSSN, 		--product 
	A.MEMAT1, 		--business source code
	C.T1T1SD, 		--business source
	A.MEMAC1, 		--class code
	D.C1C1DS, 		--class desc
	A.MEMATI, 		--contract title
	A.MEUWYR,		--underwriting year
	A.MEMAWD, 		--written date
	A.MEEKDT, 		--expiry date
	A.MEICDT, 		--inception date
	A.MEOGIC, 		--original inception date
	E.AVAVCD, 		--contract years
	A.MEEDNO, 		--endorsement no
	A.MEMADS, 		--endorsement start date
	A.MEMADE, 		--endorsement end date
	A.MEMA2V, 		--layer no
	F.AVAVDS, 		--layer desc
	A.MEDPCD, 		--producer code
	A.MEMJCD, 		--contract type code
	G.MJMJDS, 		--contract type desc
	A.MEMNCD, 		--contract sub-type
	H.MNMNDS, 		--contract sub-type desc
	I.RTSSDS, 		--contract status
	A.MEMAAU, 		--authorised flag
	A.MEMA3V, 		--cancellable flag
	A.MEMACT, 		--committed flaag
	A.MEDTLU ,		--date last updated
	A..MEMALU		--user last updated
FROM 
	IPCre_Agency_Staging.dbo.ZPKPDF00 B, 
	IPCre_Agency_Staging.dbo.ZUMEDF00 A LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHT1DF00 C 
		ON (A.MEMAT1=C.T1T1CD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHC1DF00 D ON (A.MEMAC1=D.C1C1CD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHAVDF00 E 
		ON (A.MEMA1W=E.AVVLCD AND A.MEMA1V=E.AVAVCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHAVDF00 F 
		ON (A.MEMA2W=F.AVVLCD AND A.MEMA2V=F.AVAVCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHMJDF00 G ON (A.MEMJCD=G.MJMJCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHMNDF00 H ON (A.MEMNCD=H.MNMNCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHRTDF00 I ON (A.MESSCD=I.RTSSCD) 
WHERE 
	A.MEPRCO=B.KPPRCO
ORDER BY  A.MEMANU,  A.MEMASE,  A.MEEDNO DESC
*/


--truncate table for complete refresh
truncate table IPCre_Agency_Warehouse.dbo.Policy

/* Insert Dummy record into policy table (name_key = 0) */
SELECT @policy_key = 0
Insert into IPCre_Agency_Warehouse.dbo.Policy ([policy key], [current flag],
					[assuming company key], [cedant key], [original cedant key], [broker key],  [placing broker key] ,
					[lead reinsurer key] , [underwriter key] , [loss broker key], [participating broker key] ,
					[claimant key], [major assured key], [reinsurer key], [r/i broker key], 
					[written date] , [expiry date], [inception date], [original inception date], 
					[policy start date], [policy end date], 
					[terms key], [diary key], [internal dup flag]
				) values (@policy_key , 'CURRENT' ,
					 0, 0, 0, 0, 0, 
					 0, 0, 0, 0,
					 0, 0, 0, 0,
					 '01/01/2039', '01/01/2039', '01/01/2039', '01/01/2039',
					 '01/01/2039', '01/01/2039',
					 0, 0, 'NODUPS' )

/* Inititalize previous master and seq fields */
SELECT @prev_master_no = '0'
SELECT @prev_master_seq = '0'
SELECT @prev_endorsement_start_date_input = 0
SELECT @prev_endorsement_end_date_input = 0

/* Fetch thru cursor and insert into Policy table */
OPEN policy_cur
FETCH NEXT FROM policy_cur
INTO 	@master_no ,
	@master_seq ,
	@master_ref ,
	@master_type_code ,
	@product_code ,
	@product_desc ,
	@business_source_code ,
	@business_source ,
	@class_code ,
	@class_desc ,
	@contract_title ,
	@UW_Year_input ,
	@written_date_input ,
	@expiry_date_input ,
	@inception_date_input ,
	@orig_inception_date_input  ,
	@contract_years ,
	@endorsement_no ,
	@endorsement_start_date_input ,
	@endorsement_end_date_input ,
	@layer_no ,
	@layer_desc ,
	@producer_code ,
	@contract_type_code ,
	@contract_type_desc ,
	@contract_sub_type_code ,
	@contract_sub_type_desc ,
	@contract_status ,
	@authorised_flag_code ,
	@cancellable_flag_code ,
	@committed_flag_code ,
	@date_last_updated_input ,
	@user_last_updated


/* Start While loop that will continue until cursor is completed */
while @@fetch_Status = 0
begin

	-- Set status of the record; current or not current (CURRENT = MOST RECENT ENDORSEMENT NO --> flow is controlled by cursor -> Order by .... , A.MEEDNO DESC)
	IF (@prev_master_no = @master_no) AND (@prev_master_seq = @master_seq)
		BEGIN
			IF (@endorsement_start_date_input = @prev_endorsement_start_date_input)
			AND (@endorsement_end_date_input = @prev_endorsement_end_date_input)
				BEGIN
					--if the dates are the same, mark this record as a duplicate...we will not use duplicates when generating the fact table.
					SELECT @internal_dups_flag = 'DUPS'
				END
			ELSE
				BEGIN
					SELECT @internal_dups_flag = 'NODUPS'
					SELECT @prev_endorsement_start_date_input = @endorsement_start_date_input
					SELECT @prev_endorsement_end_date_input = @endorsement_end_date_input
				END

			SELECT @current_flag = 'NOT CURRENT'
		END
	ELSE
		BEGIN
			SELECT @internal_dups_flag = 'NODUPS'
			SELECT @current_flag = 'CURRENT'
			SELECT @prev_master_no = @master_no
			SELECT @prev_master_seq = @master_seq
			SELECT @prev_endorsement_start_date_input = @endorsement_start_date_input
			SELECT @prev_endorsement_end_date_input = @endorsement_end_date_input
		END

	-- Set Contract Status = spaces (not null) if it is null
	IF @contract_status is NULL
		SELECT @contract_status = ' '

	-- Transformation for policy type; 
	exec lookup_code_sp 'Mast Status Int Status 1', @master_type_code, @master_type output

	-- If Business Source Description was not found in the query, move the code into Business Source
	IF @business_source is null
		BEGIN	
			SELECT @business_source = @business_source_code
		END

	-- Transform flags into yes/no value
	exec lookup_code_sp 'Authorised?', @authorised_flag_code, @authorised_flag output
	IF @cancellable_flag_code = 'N'
		BEGIN	
			SELECT @cancellable_flag = 'NO'
		END
	ELSE
		BEGIN
			SELECT @cancellable_flag = 'YES'
		END

	-- Transform Committed Flag
	exec lookup_code_sp 'Committed?', @committed_flag_code, @committed_flag output
			
	/* transform dates from integer to datetime */
	execute convert_date_sp @written_date_input, @written_date output
	execute convert_date_sp @expiry_date_input,  @expiry_date output
	execute convert_date_sp @inception_date_input, @inception_date output
	execute convert_date_sp @orig_inception_date_input,  @orig_inception_date output
	execute convert_date_sp @endorsement_start_date_input, @endorsement_start_date output
	execute convert_date_sp @endorsement_end_date_input,  @endorsement_end_date output
	execute convert_date_sp @date_last_updated_input, @date_last_updated output

	/* transform underwriting year date */
	SELECT @UW_Year = @UW_Year_input + 1900

	-- get name keys
	IF @endorsement_end_date_input = 0
		BEGIN	
			SELECT @endorsement_end_date_gen = @endorsement_start_date_input + 10000
		END
	ELSE	
		BEGIN	
			SELECT @endorsement_end_date_gen = @endorsement_end_date_input
	END

	--Get the name involvment keys
	exec lookup_name_involvement_sp @master_no, @master_seq, @endorsement_start_date_input, @endorsement_end_date_gen, 'ASSUMING COMPANY', @assuming_company output, @reference_dummy output
	exec lookup_name_involvement_sp @master_no, @master_seq, @endorsement_start_date_input, @endorsement_end_date_gen, 'CEDANT', @ceding_company output, @program output
	exec lookup_name_involvement_sp @master_no, @master_seq, @endorsement_start_date_input, @endorsement_end_date_gen, 'ORIGINAL CEDANT', @original_ceding_company output, @reference_dummy output
	exec lookup_name_involvement_sp @master_no, @master_seq, @endorsement_start_date_input, @endorsement_end_date_gen, 'BROKER', @broker output, @broker_ref output
	exec lookup_name_involvement_sp @master_no, @master_seq, @endorsement_start_date_input, @endorsement_end_date_gen, 'PLACING BROKER', @placing_broker output, @placing_broker_ref output
	exec lookup_name_involvement_sp @master_no, @master_seq, @endorsement_start_date_input, @endorsement_end_date_gen, 'LEAD REINSURER', @lead_reinsurer output, @reference_dummy output
	exec lookup_name_involvement_sp @master_no, @master_seq, @endorsement_start_date_input, @endorsement_end_date_gen, 'UNDERWRITER', @underwriter output, @reference_dummy output
	exec lookup_name_involvement_sp @master_no, @master_seq, @endorsement_start_date_input, @endorsement_end_date_gen, 'LOSS BROKER', @loss_broker output, @reference_dummy output
	exec lookup_name_involvement_sp @master_no, @master_seq, @endorsement_start_date_input, @endorsement_end_date_gen, 'PARTICIPATING BROKER', @part_broker output, @reference_dummy output
	exec lookup_name_involvement_sp @master_no, @master_seq, @endorsement_start_date_input, @endorsement_end_date_gen, 'CLAIMANT', @claimant output, @reference_dummy output
	exec lookup_name_involvement_sp @master_no, @master_seq, @endorsement_start_date_input, @endorsement_end_date_gen, 'MAJOR ASSURED', @maj_assured output, @reference_dummy output
	exec lookup_name_involvement_sp @master_no, @master_seq, @endorsement_start_date_input, @endorsement_end_date_gen, 'REINSURER', @reinsurer output, @reference_dummy output
	exec lookup_name_involvement_sp @master_no, @master_seq, @endorsement_start_date_input, @endorsement_end_date_gen, 'RI BROKER', @ri_broker output, @reference_dummy output


	-- get terms key
	SELECT @terms_key = A.[terms key]
	FROM 	 IPCre_Agency_Warehouse.dbo.Terms A
	WHERE A.[terms master no] = @master_no
	     AND A.[terms master seq] = @master_seq
	     AND A.[terms start date] <= @endorsement_end_date
	     AND A.[terms end date] >= @endorsement_start_date

	IF @terms_key is null
		SELECT @terms_key = 0

	-- get diary key
	SELECT @diary_key = A.[diary key]
	FROM IPCre_Agency_Warehouse.dbo.Diary A
	WHERE A.[master reference] = @master_ref

	IF @diary_key is NULL
		SELECT @diary_key = 0

	-- get profit commission: we're selecting max(avavds) because we want to set this flag to Yes if any of the records = Yes.
	SELECT @profit_commission = MAX(B.AVAVDS)
	FROM IPCre_Agency_Staging.dbo.ZUCEDF00 A, IPCre_Agency_Staging.dbo.ZHAVDF00 B
	WHERE A.CEMANU = @master_no
	      AND A.CEMASE = @master_seq
	      AND A.CERECD = 'XOL'
	      AND A.CECTCO = 'PREM'
	      AND A.CECV2F = B.AVAVCD
	      AND A.CECV2L = B.AVVLCD

	-- Increment the policy key
	SELECT 	@policy_key = @policy_key + 1
	--JH010423 Listed specific fields for insert to policy
	INSERT INTO IPCre_Agency_Warehouse.dbo.Policy ([policy key] ,[current flag] ,[master no] ,[master seq],[master reference] ,[master type] ,[product code] ,[product desc] ,[assuming company key] ,
	[cedant key] ,[program] , [original cedant key] ,[broker key] ,[broker reference] ,[placing broker key] ,[placing broker reference] ,[lead reinsurer key] ,[underwriter key] ,[loss broker key] ,
	[participating broker key] ,[claimant key] ,[major assured key] ,[reinsurer key] ,[R/I broker key] ,[business source] ,[class code] ,[class desc] ,[contract title] ,[underwriting year] ,
	[written date] ,[expiry date] ,[inception date] ,[original inception date] ,[contract years] ,[endorsement no] ,[policy start date],[policy end date] ,[layer no] ,[layer desc] ,[producer code] ,
	[contract type code],[contract type desc] ,[contract sub-type code] ,[contract sub-type desc] ,[contract status] ,[terms key] ,[authorised flag] ,[cancellable flag] ,[committed flag] ,
	[diary key] ,[date last updated],[user last updated] ,[internal dup flag] ,[profit commission] )
	VALUES (	@policy_key ,			--policy key
			@current_flag ,			--current flag
			@master_no ,			--master no
			@master_seq ,			--master seq
			@master_ref ,			--master reference
			@master_type ,			--master type
			@product_code ,		--product code
			@product_desc ,		--product desc
			@assuming_company ,		--assuming company key
			@ceding_company ,		--cedant key
			@program ,			--program
			@original_ceding_company ,	--original cedant key
			@broker ,			--broker key
			@broker_ref ,			--broker reference
			@placing_broker ,		--placing broker key
			@placing_broker_ref ,		--placing broker reference
			@lead_reinsurer ,		--lead reinsurer key
			@underwriter ,			--underwriter key
			@loss_broker ,			--loss broker key
			@part_broker ,			--participating broker key
			@claimant ,			--claimant key
			@maj_assured ,			--major assured key
			@reinsurer ,			--reinsurer key
			@ri_broker ,			--r/i broker key
			@business_source ,		--business source
			@class_code ,			--class code
			@class_desc ,			--class desc
			@contract_title ,			--contract tile
			@UW_Year ,			--underwriting year
			@written_date ,			--written date
			@expiry_date ,			--expiry date
			@inception_date ,		--inception date
			@orig_inception_date ,		--original inception date
			@contract_years ,		--contract years
			@endorsement_no ,		--endorsement no
			@endorsement_start_date ,	--endorsement start date
			@endorsement_end_date ,	--endorsement end date
			@layer_no ,			--layer no
			@layer_desc ,			--layer desc
			@producer_code ,		--producer code
			@contract_type_code ,		--contract type code
			@contract_type_desc ,		--contract type desc
			@contract_sub_type_code ,	--contract sub-type code
			@contract_sub_type_desc ,	--contract sub-type desc
			@contract_status ,		--contract status
			@terms_key ,			--terms key
			@authorised_flag ,		--authorised flag
			@cancellable_flag ,		--cancellable flag
			@committed_flag ,		--committted flag
			@diary_key ,			--diary key
			@date_last_updated ,		--date last updated
			@user_last_updated ,		--user last updated
			@internal_dups_flag ,		--internal dups flag
			@profit_commission )		--profit commission

	
	/* Fetch Next record and continue */
	FETCH NEXT FROM policy_cur
	INTO 	@master_no ,
		@master_seq ,
		@master_ref ,
		@master_type_code ,

		@product_code ,
		@product_desc ,
		@business_source_code ,
		@business_source ,
		@class_code ,
		@class_desc ,
		@contract_title ,
		@UW_Year_input ,
		@written_date_input ,
		@expiry_date_input ,
		@inception_date_input ,
		@orig_inception_date_input  ,
		@contract_years ,
		@endorsement_no ,
		@endorsement_start_date_input ,
		@endorsement_end_date_input ,
		@layer_no ,
		@layer_desc ,
		@producer_code ,
		@contract_type_code ,
		@contract_type_desc ,
		@contract_sub_type_code ,
		@contract_sub_type_desc ,
		@contract_status ,
		@authorised_flag_code ,
		@cancellable_flag_code ,
		@committed_flag_code ,
		@date_last_updated_input ,
		@user_last_updated

/* End While Loop */
end

--Update Statistics on Tablee
update statistics IPCre_Agency_Warehouse.dbo.Policy

CLOSE policy_cur
DEALLOCATE policy_cur


END





















