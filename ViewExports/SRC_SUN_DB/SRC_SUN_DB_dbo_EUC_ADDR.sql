
CREATE VIEW [dbo].[EUC_ADDR] AS

	/*****************************************************************************
	**		Name:	dbo.EUC_ADDR
	**		Desc:	View on aw_src.sun table.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
	**	  09/02/2016  Robert Mc Gonigle  Initial creation.
	**                                   Import Sun 6 Names, Addresses and Chart of Account Codes.
	**                                   AccuRev #1933. INC0264331, CCB #6292.
	******************************************************************************/
SELECT
    [ADDR_CODE],
    [UPDATE_COUNT],
    [LAST_CHANGE_USER_ID],
    [LAST_CHANGE_DATETIME],
    [STATUS],
    [S_HEAD],
    [LOOKUP],
    [TELEPHONE_NO],
    [TELEX_FAX_NO],
    [ADDR_LINE_1],
    [ADDR_LINE_2],
    [ADDR_LINE_3],
    [ADDR_LINE_4],
    [ADDR_LINE_5],
    [TOWN_CITY],
    [STATE],
    [POST_CODE],
    [COUNTRY],
    [AREA],
    [CMMNT],
    [EDI_PROFILE_ID],
    [TIME_ZONE],
    [LANG_CODE],
    [COUNTRY_CODE],
    [STATE_CODE],
    [LINK_ADDR_CODE],
    [USER_AREA],
    [WEB_PAGE_ADDR],
    [TEMP_ADDR],
    [DAG_CODE],
    [EMAIL],
    [MISC_DESCR_1],
    [MISC_DESCR_2]
	FROM AW_SRC.[sun].[EUC_ADDR]

