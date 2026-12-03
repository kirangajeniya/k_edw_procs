




CREATE VIEW dbo.ZUCO_Coverage
AS
SELECT     
	ZUCODF00.COMANU AS [Master Number], 
	ZUCODF00.COMASE AS [Master Sequence], 
	ZUCODF00.CORKRS AS [Section Sequence], 
	ZUCODF00.COSDSQ AS [Section Detail Sequence], 
	ZUCODF00.COCVSQ AS [Coverage Sequence], 
	ZUCODF00.COEDNO AS [Endorsement Number], 
	ZUCODF00.COPRCO AS [Product Code], 
	ZUCODF00.COKPSQ AS [Product Sequence], 
	ZUCODF00.CORECD AS [Section Type Code], 
	ZUCODF00.COSXCD AS [Sub-Section Type Code], 
	ZUCODF00.COCTCC AS [Coverage Category], 
	[Coverage Category Desc] = 
		case ZUCODF00.COCTCC
		when 'INT' then 'Interest'
		when 'PER' then 'Peril'
		when 'TOT' then 'Total'
		else '!!Unknown Coverage Category!!'
		end,
	ZUCODF00.COCTCO AS [Coverage Type Code], 
	ZUCODF00.CODGSQ AS [Deduction Group Sequence], 
	ZUCODF00.COITGQ AS [Item Group Code], 
	ZUCODF00.COCVNG AS [Coverage Narrative Group], 
	ZUCODF00.COASCD AS [Accum Schedule Code], 
	ZUCODF00.COUNDT AS [Unit Sequence], 
	ZUCODF00.CORTCD AS [Rating Basis Code], 
	ZUCODF00.COCPST AS [Coverage Start Date], 
	ZUCODF00.COCPED AS [Coverage End Date], 
	ZUCODF00.COCOMS AS [Cvg Maintenance Status], 
	[Cvg Maintenance Status Desc] = 
		case ZUCODF00.COCOMS
		when '0' then 'Previous'
		when '1' then 'Current'
		when '2' then 'Cancelled'
		else '!!Unknown Cvg Maintenance Status!!'
		end,
	ZUCODF00.COOGCU AS [Original Currency], 
	ZUCODF00.COCVLA AS [Limit Amount], 
	ZUCODF00.COD1OC AS [Deductible 1 Currency], 
	ZUCODF00.COXSAM AS [Deductible 1], 
	ZUCODF00.COD2OC AS [Deductible 2 Currency], 
	ZUCODF00.CORAAM AS [Deductible 2], 
	ZUCODF00.COD2QL AS [Deductible 2 Qualifier], 
	[Deductible 2 Qualifier Desc] = 
		case ZUCODF00.COD2QL
		when 'D' then 'Divider'
		when 'M' then 'Multiplier'
		else '!!Unknown Deductible 2 Qualifier!!'
		end,
	ZUCODF00.COCVAC AS [A/C Currency Code], 
	ZUCODF00.COCVPR AS [Premium Rate], 
	ZUCODF00.COCVA1 AS Premium, 
	ZUCODF00.COEAEA AS [Exchange Rate], 
	ZUCODF00.COCVAP AS [Annualised Premium], 
	ZUCODF00.COPBAM AS [Rating Basis Amount], 
	ZUCODF00.COCVN1 AS [Coverage Number 1], 
	ZUCODF00.COCVT1 AS [Coverage Number Type 1], 
	ZUCODF00.COCVN2 AS [Coverage Number 2], 
	ZUCODF00.COCVT2 AS [Coverage Number Type 2], 
	ZUCODF00.COCVUG AS [Coverage Usage], 
	[Coverage Usage Desc] = 
		case ZUCODF00.COCVUG
		when 'A' then 'Exposure'
		when 'B' then 'Both'
		when 'P' then 'Premium'
		else '!!Unknown Coverage Usage!!'
		end,
	ZUCODF00.COCVMJ AS [Major Coverage Flag], 
	[Major Coverage  Desc] = 
		case ZUCODF00.COCVMJ
		when '1' then 'Premium'
		when '2' then 'Exps for Section'
		when '4' then 'Exps on Section Only'
		when '3' then 'Exps on Section Detail'
		when '5' then 'Prm & Exps on Sect'
		when '6' then 'Prm & Exps on SD'
		when '7' then 'Prm & Exps on Sect Only'
		else '!!Unknown Major Coverage !!'
		end,
	ZUCODF00.COCVPF AS [Premium Processing Flag], 
	[Premium Processing Flag Desc] = 
		case ZUCODF00.COCVPF
		when '0' then 'Do Not Process Premium'
		when '1' then 'Premium to Process'
		when '2' then 'Premium Processed'
		else '!!Unknown Premium Processing Flag!!'
		end,
	ZUCODF00.COCV1L AS [Cvg Flag 1 Val List Code], 
	ZUCODF00.COCV1F AS [Coverage Flag 1], 
	ZUCODF00.COCV2L AS [Cvg Flag 2 Val List Code], 
	ZUCODF00.COCV2F AS [Coverage Flag 2], 
	ZUCODF00.COCV3L AS [Cvg Flag 3 Val List Code], 
	ZUCODF00.COCV3F AS [Coverage Flag 3], 
	ZUCODF00.COCOP1 AS [Coverage Status], 
	[Coverage Status Desc] = 
		case ZUCODF00.COCOP1
		when '0' then 'Incomplete - Dtls 1st'
		when '1' then 'Incomplete - Dtls 2nd'
		when '2' then 'Unconfirmed'
		when '3' then 'Confirmed'
		else '!!Unknown Coverage Status!!'
		end,
	ZUCODF00.COCOP2 AS [Coverage Processing Fg 2], 
	ZUCODF00.COCOP3 AS [Coverage Processing Fg 3], 
	ZUCODF00.COCOP4 AS [Coverage Processing Fg 4]

FROM         AWAC_Staging.dbo.ZUCODF00_Coverage as ZUCODF00









