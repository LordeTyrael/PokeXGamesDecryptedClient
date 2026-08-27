-- chunkname: @/assets/modules/stdlib/const.klua

EaseEquation = {
	Elastic = 10,
	Back = 9,
	Bounce = 8,
	Circular = 7,
	Exponential = 6,
	Sinusoidal = 5,
	Quintic = 4,
	Quartic = 3,
	Cubic = 2,
	Quadratic = 1,
	Linear = 0
}
EaseFunction = {
	Out = 1,
	In = 0,
	InOut = 2
}
LoopDirection = {
	Reverse = 1,
	Normal = 0,
	AlternateReverse = 3,
	Alternate = 2
}
HttpStatus = {
	BadGateway = 502,
	InternalServerError = 500,
	ParsingError = 445,
	ConnectionError = 444,
	OperationAborted = 499,
	ClientDisconnect = 499,
	Gone = 410,
	NotFound = 404,
	Unauthorized = 401,
	BadRequest = 400,
	Ok = 200
}
ExceptionMessageByCategory = {
	LoginError = function()
		return tr("Login Error")
	end,
	HttpError = function()
		return tr("HTTP Error")
	end,
	LuaError = function()
		return tr("Lua Error")
	end
}
SystemErrorCode = {
	OperationAborted = 125,
	WouldBlock = 11,
	TryAgain = 11,
	TimedOut = 110,
	ShutDown = 108,
	OperationNotSupported = 95,
	NotSocket = 88,
	NotConnected = 107,
	NoProtocolOption = 92,
	NoPermission = 1,
	NoMemory = 12,
	NoBufferSpace = 105,
	NoDescriptors = 24,
	NetworkUnreachable = 101,
	NetworkReset = 102,
	NetworkDown = 100,
	NameTooLong = 36,
	MessageSize = 90,
	InvalidArgument = 22,
	Interrupted = 4,
	InProgress = 115,
	HostUnreachable = 113,
	Fault = 14,
	Eof = 2,
	ConnectionReset = 104,
	ConnectionRefused = 111,
	ConnectionAborted = 103,
	BrokenPipe = 32,
	BadDescriptor = 9,
	AlreadyStarted = 114,
	AlreadyConnected = 106,
	AddressInUse = 98,
	AddressFamilyNotSupported = 97,
	AccessDenied = 13
}
SystemErrorMessage = {
	{
		code = SystemErrorCode.AccessDenied,
		message = function()
			return tr("Permission denied.")
		end
	},
	{
		code = SystemErrorCode.AddressFamilyNotSupported,
		message = function()
			return tr("Address family not supported by protocol.")
		end
	},
	{
		code = SystemErrorCode.AddressInUse,
		message = function()
			return tr("Address already in use.")
		end
	},
	{
		code = SystemErrorCode.AlreadyConnected,
		message = function()
			return tr("Transport endpoint is already connected.")
		end
	},
	{
		code = SystemErrorCode.AlreadyStarted,
		message = function()
			return tr("Operation already in progress.")
		end
	},
	{
		code = SystemErrorCode.BadDescriptor,
		message = function()
			return tr("Bad file descriptor.")
		end
	},
	{
		code = SystemErrorCode.BrokenPipe,
		message = function()
			return tr("Broken pipe.")
		end
	},
	{
		code = SystemErrorCode.ConnectionAborted,
		message = function()
			return tr("A connection has been aborted.")
		end
	},
	{
		code = SystemErrorCode.ConnectionRefused,
		message = function()
			return tr("Connection refused.")
		end
	},
	{
		code = SystemErrorCode.ConnectionReset,
		message = function()
			return tr("A existing connection was forcibly closed by the remote host.")
		end
	},
	{
		code = SystemErrorCode.Eof,
		message = function()
			return tr("Connection closed by remote host.")
		end
	},
	{
		code = SystemErrorCode.Fault,
		message = function()
			return tr("Bad address.")
		end
	},
	{
		code = SystemErrorCode.HostUnreachable,
		message = function()
			return tr("No route to host.")
		end
	},
	{
		code = SystemErrorCode.InProgress,
		message = function()
			return tr("Operation now in progress.")
		end
	},
	{
		code = SystemErrorCode.Interrupted,
		message = function()
			return tr("Interrupted system call.")
		end
	},
	{
		code = SystemErrorCode.InvalidArgument,
		message = function()
			return tr("Invalid argument.")
		end
	},
	{
		code = SystemErrorCode.MessageSize,
		message = function()
			return tr("Message too long.")
		end
	},
	{
		code = SystemErrorCode.NameTooLong,
		message = function()
			return tr("The name was too long.")
		end
	},
	{
		code = SystemErrorCode.NetworkDown,
		message = function()
			return tr("Network is down.")
		end
	},
	{
		code = SystemErrorCode.NetworkReset,
		message = function()
			return tr("Network dropped connection on reset.")
		end
	},
	{
		code = SystemErrorCode.NetworkUnreachable,
		message = function()
			return tr("Network is unreachable.")
		end
	},
	{
		code = SystemErrorCode.NoDescriptors,
		message = function()
			return tr("Too many open files.")
		end
	},
	{
		code = SystemErrorCode.NoBufferSpace,
		message = function()
			return tr("No buffer space available.")
		end
	},
	{
		code = SystemErrorCode.NoMemory,
		message = function()
			return tr("Cannot allocate memory.")
		end
	},
	{
		code = SystemErrorCode.NoPermission,
		message = function()
			return tr("Operation not permitted.")
		end
	},
	{
		code = SystemErrorCode.NoProtocolOption,
		message = function()
			return tr("Protocol not available.")
		end
	},
	{
		code = SystemErrorCode.NotConnected,
		message = function()
			return tr("Transport endpoint is not connected.")
		end
	},
	{
		code = SystemErrorCode.NotSocket,
		message = function()
			return tr("Socket operation on non-socket.")
		end
	},
	{
		code = SystemErrorCode.OperationAborted,
		message = function()
			return tr("Operation canceled.")
		end
	},
	{
		code = SystemErrorCode.OperationNotSupported,
		message = function()
			return tr("Operation not supported.")
		end
	},
	{
		code = SystemErrorCode.ShutDown,
		message = function()
			return tr("Cannot send after transport endpoint shutdown.")
		end
	},
	{
		code = SystemErrorCode.TimedOut,
		message = function()
			return tr("Connection timed out.")
		end
	},
	{
		code = SystemErrorCode.TryAgain,
		message = function()
			return tr("Resource temporarily unavailable.")
		end
	},
	{
		code = SystemErrorCode.WouldBlock,
		message = function()
			return tr("The socket is marked non-blocking and the requested operation would block.")
		end
	},
	{
		code = 10054,
		translateTo = SystemErrorCode.ConnectionReset
	}
}
LogLevel = {
	DebugGreen = 1,
	Debug = 0,
	Nothing = -1,
	Server = 9,
	Print = 8,
	Fatal = 7,
	Error = 6,
	Warning = 5,
	DebugYellow = 4,
	DebugBlue = 3,
	DebugPink = 2
}
BlendMode = {
	MultiplyMixed = 4,
	Add = 3,
	Multiply = 2,
	Blend = 1,
	Replace = 0
}
OpenDialogFlags = {
	File = 1,
	MultiSelect = 8,
	SelectFolder = 4,
	Save = 2
}
DayCyclePeriod = {
	Night = 1,
	Day = 0
}
