
CREATE VIEW [dbo].[USC_ACNT] AS

	/*****************************************************************************
	**		Name:	dbo.USC_ACNT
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
    [ACNT_CODE],
    [UPDATE_COUNT],
    [LAST_CHANGE_USER_ID],
    [LAST_CHANGE_DATETIME],
    [DESCR],
    [S_HEAD],
    [LOOKUP],
    [DAG_CODE],
    [ACNT_TYPE],
    [BAL_TYPE],
    [STATUS],
    [SUPPRESS_REVAL],
    [LONG_DESCR],
    [CONV_CODE_CTRL],
    [DFLT_CURR_CODE],
    [ALLOCN_IN_PROGRESS],
    [LINK_ACNT],
    [RPT_CONV_CTRL],
    [USER_AREA],
    [CR_LIMIT],
    [ENTER_ANL_1],
    [ENTER_ANL_2],
    [ENTER_ANL_3],
    [ENTER_ANL_4],
    [ENTER_ANL_5],
    [ENTER_ANL_6],
    [ENTER_ANL_7],
    [ENTER_ANL_8],
    [ENTER_ANL_9],
    [ENTER_ANL_10],
    [OIL],
    [CV4_DFLT_CURR_CODE],
    [CV4_CONV_CODE_CTRL],
    [CV5_DFLT_CURR_CODE],
    [CV5_CONV_CODE_CTRL],
    [BANK_CURR_REQD],
    [ACNT_LINKS_ALLOWED],
    [PASP_ACNT_TYPE],
    [DR_CR],
    [ACNT_SUB_TYPE]
	FROM AW_SRC.[sun].[USC_ACNT]

