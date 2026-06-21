const https = require('https');
const {onRequest} = require("firebase-functions/v2/https");
const {logger} = require("firebase-functions/v2");

// API Key abhi bhi hardcoded hai (DEBUGGING KE LIYE)
// BAAD MEIN SECRET MANAGER WALA TAREQA WAPAS LAGANA HAI
const OPENAI_API_KEY = new OpenAI({
  apiKey: process.env.OPENAI_API_KEY
});

// Helper function to call OpenAI API
async function callOpenAI(messages, model = "gpt-3.5-turbo", maxTokens = 1000) {
  if (!OPENAI_API_KEY) {
    logger.error("OpenAI API Key is not configured in callOpenAI helper.");
    throw new Error("Server configuration error: API key missing.");
  }

  const apiRequestBody = JSON.stringify({
    model: model,
    messages: messages,
    max_tokens: maxTokens,
    temperature: 0.7,
  });

  const options = {
    hostname: 'api.openai.com',
    port: 443,
    path: '/v1/chat/completions',
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Authorization': `Bearer ${OPENAI_API_KEY}`,
      'Content-Length': Buffer.byteLength(apiRequestBody)
    }
  };

  return new Promise((resolve, reject) => {
    const req = https.request(options, (res) => {
      let data = '';
      res.on('data', (chunk) => { data += chunk; });
      res.on('end', () => {
        if (res.statusCode === 200) {
          try {
            const responseData = JSON.parse(data);
            if (responseData.choices && responseData.choices.length > 0 && responseData.choices[0].message && responseData.choices[0].message.content) {
              resolve(responseData.choices[0].message.content.trim());
            } else {
              logger.error("OpenAI callOpenAI - response format unexpected:", responseData);
              reject(new Error("Unexpected format from OpenAI response."));
            }
          } catch (parseError) {
            logger.error("OpenAI callOpenAI - Error parsing JSON response:", parseError, {rawResponse: data});
            reject(new Error("Failed to parse JSON response from OpenAI."));
          }
        } else {
          logger.error("OpenAI callOpenAI - API returned an error:", {statusCode: res.statusCode, body: data});
          let errorMsg = `OpenAI API error (Status: ${res.statusCode}).`;
          try { const errJson = JSON.parse(data); if(errJson.error && errJson.error.message) errorMsg += ` OpenAI: ${errJson.error.message}`; } catch(e){}
          reject(new Error(errorMsg));
        }
      });
    });
    req.on('error', (networkError) => {
      logger.error("OpenAI callOpenAI - Network error:", networkError);
      reject(new Error("Network issue while contacting OpenAI."));
    });
    req.write(apiRequestBody);
    req.end();
  });
}


exports.generateStoryOpenAI = onRequest(
    {
        region: 'us-central1',
        timeoutSeconds: 300, // Images ke liye timeout barha dein (5 minutes)
        memory: '1GiB',      // Memory bhi barha dein, image processing heavy ho sakti hai
        // secrets: [...] // YEH ABHI COMMENTED HAI HARDCODED KEY KI WAJAH SE
    },
    async (req, res) => {
        logger.info("<<<<< AI Story Generator - Cloud Function v2.0 (Image Support Test) >>>>>");

        res.set('Access-Control-Allow-Origin', '*');
        res.set('Access-Control-Allow-Methods', 'POST, GET, OPTIONS');
        res.set('Access-Control-Allow-Headers', 'Content-Type, Authorization');

        if (req.method === 'OPTIONS') {
            res.status(204).send('');
            return;
        }
        if (req.method !== 'POST') {
            res.status(405).send({ error: 'Method Not Allowed. Please use POST.' });
            return;
        }

        const textPrompt = req.body.text_prompt; // User ka optional text prompt
        const imageUrls = req.body.image_urls;  // Firebase Storage se image URLs ki list

        if (!textPrompt && (!imageUrls || imageUrls.length === 0)) {
            logger.error("Request mein na text_prompt hai na hi image_urls.");
            res.status(400).send({ error: "Request body mein 'text_prompt' ya 'image_urls' (array) zaroori hai." });
            return;
        }
        
        logger.info(`API Key loaded (first 5 chars: ${OPENAI_API_KEY ? OPENAI_API_KEY.substring(0,5) : 'N/A'}...).`);
        if (textPrompt) logger.info("Received text prompt:", textPrompt.substring(0,50));
        if (imageUrls) logger.info("Received image URLs:", imageUrls.length);


        try {
            let storyPromptMaterial = "";
            if (textPrompt) {
                storyPromptMaterial += `Base idea: ${textPrompt}\n\n`;
            }

            if (imageUrls && imageUrls.length > 0) {
                logger.info(`Generating descriptions for ${imageUrls.length} images...`);
                const imageDescriptions = [];
                // Har image ke liye description generate karein
                // Hum ek waqt mein ek image process karenge taake complexity kam rahe
                // Zyada images ke liye, Promise.all istemal kar sakte hain parallel processing ke liye
                for (let i = 0; i < imageUrls.length; i++) {
                    const imageUrl = imageUrls[i];
                    logger.info(`   Processing image ${i + 1}: ${imageUrl}`);
                    try {
                        const visionMessages = [
                            {
                                role: "user",
                                content: [
                                    { type: "text", text: "Describe this image in a few concise sentences focusing on key elements, people, place, objects, and overall mood relevant for storytelling. Be descriptive but not overly verbose." },
                                    { type: "image_url", image_url: { url: imageUrl, detail: "low" } } // detail: "low" or "high"
                                ]
                            }
                        ];
                        // GPT-4 Turbo vision model istemal karein
                        const description = await callOpenAI(visionMessages, "gpt-4-turbo", 200); // Max tokens kam rakhein description ke liye
                        imageDescriptions.push(`Scene ${i + 1}: ${description}`);
                        logger.info(`   Description for image ${i + 1}: ${description.substring(0, 50)}...`);
                    } catch (visionError) {
                        logger.error(`   Error generating description for image ${imageUrl}:`, visionError);
                        imageDescriptions.push(`Scene ${i + 1}: (Could not analyze this image - ${visionError.message})`);
                    }
                }
                storyPromptMaterial += "Visual elements from the moments include:\n" + imageDescriptions.join("\n") + "\n\n";
            }
            
            if (storyPromptMaterial.trim() === "") {
                 logger.info("No material for story prompt (text or image descriptions).");
                 res.status(400).send({ error: "Could not generate story prompt material from input." });
                 return;
            }

            // Ab final story generate karein
            const finalStoryPrompt = `Based on the following information, write a coherent and engaging story or journal entry. ${storyPromptMaterial} Make it flow naturally. If there was a text prompt, use it as the central theme or starting point.`;
            logger.info("Final prompt for story generation:", finalStoryPrompt.substring(0,100) + "...");

            const storyMessages = [
                { role: "system", content: "You are an exceptionally creative storyteller for all ages. Your stories are engaging, imaginative, and well-structured. Weave together the provided scenes and ideas into a beautiful narrative." },
                { role: "user", content: finalStoryPrompt }
            ];
            
            // GPT-3.5 Turbo ya GPT-4 text model istemal karein story generation ke liye
            const generatedStory = await callOpenAI(storyMessages, "gpt-3.5-turbo", 1000); // Ya "gpt-4-turbo"
            
            logger.info("OpenAI se final story successfully generate ho gayi.");
            res.status(200).send({ story: generatedStory });

        } catch (error) {
            logger.error("Story generation process mein error:", error);
            res.status(500).send({ error: `Failed to generate story: ${error.message}` });
        }
    }
);