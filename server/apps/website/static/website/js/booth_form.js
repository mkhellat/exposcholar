document.addEventListener('DOMContentLoaded', function () {
    // DOM elements
    const toggleCameraBtn = document.getElementById('toggleCameraBtn')
    const switchCameraBtn = document.getElementById('switchCameraBtn')
    const captureBtn = document.getElementById('captureBtn')
    const retakeBtn = document.getElementById('retakeBtn')
    const acceptBtn = document.getElementById('acceptBtn')
    const cameraContainer = document.getElementById('cameraContainer')
    const previewContainer = document.getElementById('previewContainer')
    const cameraFeed = document.getElementById('cameraFeed')
    const photoCanvas = document.getElementById('photoCanvas')
    const hiddenImageInput = document.getElementById('hiddenImageInput')
    const originalFileInput = document.querySelector('input[name="image"]')

    // Variables
    let stream = null
    let facingMode = 'environment' // Start with back camera

    // Initialize canvas context
    const canvas = photoCanvas
    let ctx = null
    
    // Initialize canvas context safely
    if (canvas) {
        ctx = canvas.getContext('2d')
    } else {
        console.error('Canvas element not found! Make sure photoCanvas element exists in the DOM.')
    }

    // Function to start camera
    async function startCamera() {
        if (stream) {
            stopCamera()
        }

        try {
            stream = await navigator.mediaDevices.getUserMedia({
                video: { facingMode: facingMode },
                audio: false
            })

            cameraFeed.srcObject = stream
            cameraContainer.classList.remove('d-none')
            toggleCameraBtn.innerHTML = '<i class="bi bi-x-circle me-1"></i>Close Camera'
        } catch (err) {
            console.error('Error accessing camera:', err)
            alert('Unable to access camera. Please make sure you have granted camera permissions or try using a different browser.')
        }
    }

    // Function to stop camera
    function stopCamera() {
        if (stream) {
            stream.getTracks().forEach((track) => track.stop())
            stream = null
            cameraFeed.srcObject = null
            cameraContainer.classList.add('d-none')
            toggleCameraBtn.innerHTML = '<i class="bi bi-camera-fill me-1"></i>Open Camera'
        }
    }

    // Function to capture photo
    function capturePhoto() {
        if (!stream || !canvas || !ctx) return

        // Set canvas dimensions to match video
        const videoWidth = cameraFeed.videoWidth
        const videoHeight = cameraFeed.videoHeight

        // Use 4:3 aspect ratio for consistent photos
        canvas.width = videoWidth
        canvas.height = videoHeight

        // Draw video frame to canvas
        ctx.drawImage(cameraFeed, 0, 0, canvas.width, canvas.height)

        // Show preview, hide camera
        cameraContainer.classList.add('d-none')
        previewContainer.classList.remove('d-none')
    }

    // Function to convert canvas to File object
    function canvasToFile() {
        return new Promise((resolve) => {
            if (!canvas) {
                console.error('Canvas not available for file conversion')
                resolve(null)
                return
            }
            
            canvas.toBlob(
                (blob) => {
                    const fileName = `booth_photo_${Date.now()}.jpg`
                    const file = new File([blob], fileName, { type: 'image/jpeg' })
                    resolve(file)
                },
                'image/jpeg',
                0.9
            ) // 90% quality JPEG
        })
    }

    // Event: Toggle camera
    toggleCameraBtn.addEventListener('click', function () {
        if (cameraContainer.classList.contains('d-none')) {
            startCamera()
            previewContainer.classList.add('d-none')
        } else {
            stopCamera()
        }
    })

    // Event: Switch camera
    switchCameraBtn.addEventListener('click', function () {
        facingMode = facingMode === 'environment' ? 'user' : 'environment'
        startCamera()
    })

    // Event: Capture photo
    captureBtn.addEventListener('click', capturePhoto)

    // Event: Retake photo
    retakeBtn.addEventListener('click', function () {
        previewContainer.classList.add('d-none')
        startCamera()
    })

    // Event: Accept photo
    acceptBtn.addEventListener('click', async function () {
        const file = await canvasToFile()
        
        if (!file) {
            console.error('Failed to create file from canvas')
            return
        }

        // Create a FileList-like object
        const dataTransfer = new DataTransfer()
        dataTransfer.items.add(file)

        // Update the hidden input with the captured image file
        hiddenImageInput.files = dataTransfer.files

        // Clone the captured file to the original file input to ensure form validation works
        originalFileInput.files = dataTransfer.files

        // Show success message
        previewContainer.classList.add('d-none')
        toggleCameraBtn.innerHTML = '<i class="bi bi-check-circle me-1"></i>Photo Added'
        toggleCameraBtn.classList.remove('btn-outline-primary')
        toggleCameraBtn.classList.add('btn-success')

        // Stop the camera
        stopCamera()
    })

    // Handle file input change
    originalFileInput.addEventListener('change', function () {
        if (originalFileInput.files && originalFileInput.files[0]) {
            // Copy selected file to hidden input
            const dataTransfer = new DataTransfer()
            dataTransfer.items.add(originalFileInput.files[0])
            hiddenImageInput.files = dataTransfer.files

            // Update UI
            toggleCameraBtn.innerHTML = '<i class="bi bi-file-image me-1"></i>File Selected'
            toggleCameraBtn.classList.remove('btn-outline-primary')
            toggleCameraBtn.classList.add('btn-success')

            // If camera is open, close it
            stopCamera()
            previewContainer.classList.add('d-none')
        }
    })

    // Cleanup on page unload
    window.addEventListener('beforeunload', stopCamera)
})
