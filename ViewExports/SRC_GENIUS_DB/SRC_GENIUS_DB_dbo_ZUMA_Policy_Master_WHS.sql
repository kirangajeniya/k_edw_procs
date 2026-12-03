

CREATE VIEW dbo.ZUMA_Policy_Master_WHS
AS
SELECT      
	ZUMADF00.MAMANU AS [Master Number],
	ZUMADF00.MAMASE AS [Master Sequence],
	ZUMADF00.MAMATI AS [Master Title], 
	ZUMADF00.MAMADS AS [Master Start Date], 
	ZUMADF00.MAMADE AS [Master End Date], 
	ZUMADF00.MAMAMT AS [Master Maintenance Status],
	[Master Maintenance Status Desc] = 
		case ZUMADF00.MAMAMT
		when '1' then 'Current'
		when '2' then 'Cancelled'
		else '!!Unknown Status!!'
		end,
	ZUMADF00.MASSCD AS [Master Status Code], 
	ZUMADF00.MAMAPC AS [Master Product Code], MAMAPS AS [Master Product Sequence], 
	ZUMADF00.MAMAI1 AS [Master Internal Status 1], 
	[Master Type Desc] = 
		case ZUMADF00.MAMAI1
		when '1' then 'Policy'
		when '2' then 'Quote'
		when '3' then 'Declinature'
		when '4' then 'Promise'
		else '!!Unknown Status!!'
		end,
	ZUMADF00.MAMAI2 AS [Master Internal Status 2],
	[Master LifeCycle Status Desc] = 
	case ZUMADF00.MAMAI1
		when '1' then 'Current'
		when '2' then 'Renewed'
		when '3' then 'Cancelled Mid-Term'
		when '4' then 'Lapsed'
		when '5' then 'Not Taken Up'
		when '6' then 'Taken Up'
		else '!!Unknown Status!!'
		end,
	ZUMADF00.MAMANG AS [Master Narrative Group Code],
	ZUMADF00.MAICDT AS [Inception Date], MAUWYR AS [Underwriting Year], 
	ZUMADF00.MAOGIC AS [Orginal Inception Date],
	ZUMADF00.MAEKDT AS [Expiry Date], MAMAWD AS [Written Date], 
	ZUMADF00.MAINTM AS [Inception Time], MAEXTM AS [Expiry Time], 
	ZUMADF00.MAPORF AS [Master Reference], 
	ZUMADF00.MAMASN AS [Master Slip Number], 
	ZUMADF00.MAMJCD AS [Master Major Type Code], 
	ZUMADF00.MAMNCD AS [Master Minor Type Code], 
	ZUMADF00.MAMAIT AS [Internal Master Type], 
	ZUMADF00.MAPNSN AS [Assured Name Code], 
	[Master Major Type Desc] = 
	case ZUMADF00.MAPNSN
		when ' ' then 'Inwards'
		when '1' then 'F - Facppn'
		when '2' then 'G - FacNon-Ppn'
		when '3' then 'T - TreatyPpn'
		when '4' then 'U - TreatyNon-Ppn'
		when '5' then 'D - Direct (Old Value)'
		when '6' then 'V - PpnPrem, XLClaim'
		else '!!Unknown Master Major Type!!'
		end,
	ZUMADF00.MABRNC AS [Broker Name Code], 
	ZUMADF00.MADPCD AS [Department Code], 
	ZUMADF00.MAMABN AS [Branch Name Code], 
	ZUMADF00.MAMAA1 AS [Master 1st Area Code], 
	ZUMADF00.MAMAA2 AS [Master 2nd Area Code], 
	ZUMADF00.MAMAA3 AS [Master 3rd Area Code], 
	ZUMADF00.MACYOR AS [Country of Origin], 
	ZUMADF00.MAMAC1 AS [Master Class 1 Code], 
	ZUMADF00.MAMAT1 AS [Master Class 2 Code], 
	ZUMADF00.MASRPC AS [Share %], 
	ZUMADF00.MABLCD AS [Basis of Line], 
	ZUMADF00.MAMARQ AS [Retain Quote Flag], 
	ZUMADF00.MAMA1W AS [Mast Fg1 value List Code], 
	ZUMADF00.MAMA1V AS [Master Flag 1], 
	ZUMADF00.MAMA2W AS [Mast Fg2 value List Code],
	ZUMADF00.MAMA2V AS [Master Flag 2],
	ZUMADF00.MAMA3W AS [Mast Fg3 value List Code],
	ZUMADF00.MAMA3V AS [Master Flag 3], 
	ZUMADF00.MAPCFG AS [Parent/Child Flag], 
	[Parent/Child Desc] = 
	case ZUMADF00.MAPCFG
		when '1' then 'Declaration'
		when '2' then 'Lineslip'
		else '!!Unknown Parent/Child Desc!!'
		end,
	ZUMADF00.MACNCD AS [Company Name Code], 
	ZUMADF00.MADTLU AS [Date Last Updated], 
	ZUMADF00.MAMALU AS [User Last Updated], 
	ZUMADF00.MAMAP1 AS [Master Processing Flag 1], 
	ZUMADF00.MAMAP2 AS [Master Processing Flag 2], 
	ZUMADF00.MAMAP3 AS [Master Processing Flag 3],                       
	ZUMADF00.MAMAP4 AS [ISYS/Genius Policy], 
	ZUMADF00.MAMAS1 AS [Security Type One], 
	ZUMADF00.MAMAS2 AS [Security Field One], 
	ZUMADF00.MAMAS3 AS [Security Type Two],                       
	ZUMADF00.MAMAS4 AS [Security Field Two], 
	ZUMADF00.MAMAIO AS [Inwards/Outwards Flag], 
	[Inwards/Outwards  Desc] = 
	case ZUMADF00.MAMAIO
		when '1' then 'Inwards'
		when '2' then 'Outwards'
		else '!!Unknown Inwards/Outwards!!'
		end,
	ZUMADF00.MAMASK AS [Skeleton Risk Flag], 
	[Skeleton Risk  Desc] = 
	case ZUMADF00.MAMASK
		when '1' then 'Skeleton'
		when '0' then 'Not Skeleton'
		else '!!Unknown Skeleton Flag!!'
		end,
	ZUMADF00.MAMAAU AS [Authorise?],                
	[Authorize  Desc] = 
	case ZUMADF00.MAMAAU
		when '1' then 'Authorized'
		when '2' then 'Unauthorized'
		else '!!Unknown Authorize Status!!'
		end,       
	ZUMADF00.MAMAST AS [Endorsement Status], 
	[Endorsement  Desc] = 
	case ZUMADF00.MAMAST
		when '1' then 'Authorized'
		when '2' then 'Unauthorized'
		else '!!Unknown Endorsement Status!!'
		end,       
	ZUMADF00.MAMARW AS [Renewal Status], 
	[Renewal  Desc] = 
	case ZUMADF00.MAMARW
		when '1' then 'Renewed (New)'
		when '2' then 'No Renewal (New)'
		when '3' then 'Manual'
		when '4' then 'Not Renewed'
		when '5' then 'Renewed, Stage 2 pending'
		when '6' then 'Renewed'
		when '7' then '*MANUAL*'
		when '8' then '*BATCH*'
		when '9' then '*NORNWL'
		when 'X' then 'Process Complete'
		else '!!Unknown Renewal Status!!'
		end,   
	ZUMADF00.MAMAPR AS [Printed?],   
	ZUMADF00.MAMACT AS [Committed?], 
	[Committed Status  Desc] = 
	case ZUMADF00.MAMACT
		when '0' then 'No'
		when '1' then 'Yes'
		else '!!Unknown Committed Status!!'
		end,   
	ZUMADF00.MAMANR AS [New/Renewal Business Flag], 
	[New/Renewal Business Status  Desc] = 
	case ZUMADF00.MAMANR
		when '1' then 'New'
		when '2' then 'Renewal'
		else '!!Unknown New/Renewal Business Status!!'
		end,   
	ZUMADF00.MAMARM AS [Related Master Number], 
	ZUMADF00.MAMARS AS [Related Master Sequence], 
	ZUMADF00.MALMNO AS [Link Master Number], 
	ZUMADF00.MALMSQ AS [Link Master Sequence], 
	ZUMADF00.MAMAEO AS [Master Endorsement Number]
FROM         AWAC_Staging.dbo.ZUMADF00_Master_WHS as ZUMADF00 























